// Used by Customer and barber · Shop Details, My Reviews and Barber Profile.
// Loads verified ratings and checks the appointment behind a review.
// Loads verified customer reviews, shop ratings and review targets.
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../model/appointment.dart';

// Public review data intentionally excludes customer names, UIDs and contacts.
class CustomerReview {
  const CustomerReview({required this.id, required this.rating,
    required this.comment, required this.createdAt});

  final String id;
  final int rating;
  final String comment;
  final DateTime? createdAt;

  factory CustomerReview.fromMap(String id, Map<String, dynamic> data) {
    final rating = data['rating'];
    if (rating is! int || rating < 1 || rating > 5) {
      throw const FormatException('Invalid review rating');
    }
    final timestamp = data['createdAt'];
    return CustomerReview(id: id, rating: rating,
        comment: data['comment'] as String,
        createdAt: timestamp is Timestamp ? timestamp.toDate() : null);
  }
}

class ShopReviewFeed {
  ShopReviewFeed(this.reviews, {required this.isCached});
  final List<CustomerReview> reviews;
  final bool isCached;

  int get count => reviews.length;
  late final double average = count == 0 ? 0.0 :
  reviews.fold<int>(0, (total, review) => total + review.rating) / count;
  String get label => count == 0 ? 'No reviews yet' :
  '${average.toStringAsFixed(1)} ($count)';
}

class ReviewTarget {
  const ReviewTarget(this.appointment, this.review);
  final CustomerAppointment appointment;
  final CustomerReview? review;
}

class ReviewException implements Exception {
  const ReviewException(this.message);
  final String message;
  @override
  String toString() => message;
}

class CustomerReviewRepo {
  CustomerReviewRepo({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  // A separate collection keeps old demo/unverified reviews out of real ratings.
  CollectionReference<Map<String, dynamic>> get _reviews =>
      _db.collection('verifiedReviews');

  static final _activeFeeds = <(FirebaseFirestore, String, String), _SharedReviewFeed>{};

  // Share one query between cards, detail pages and rating filters. Release
  // the subscription and cached feed when the final listener leaves.
  Stream<ShopReviewFeed> watchShopReviews(String barberId) => Stream.multi((sink) {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      sink.addError(const ReviewException('Sign in to view ratings.'));
      sink.close();
      return;
    }
    final key = (_db, uid, barberId);
    final entry = _activeFeeds.putIfAbsent(key, () => _SharedReviewFeed());
    entry.listeners.add(sink);
    if (entry.latest != null) sink.add(entry.latest!);
    if (entry.error != null) sink.addError(entry.error!);
    sink.onCancel = () async {
      entry.listeners.remove(sink);
      if (entry.listeners.isEmpty) {
        if (identical(_activeFeeds[key], entry)) _activeFeeds.remove(key);
        // Stop the previous listener before continuing.
        await entry.subscription?.cancel();
      }
    };
    entry.subscription ??= _watchShopReviews(barberId).listen((feed) {
      if (_auth.currentUser?.uid != uid) {
        entry.latest = null;
        entry.error = const ReviewException('Account changed.');
        for (final listener in entry.listeners.toList()) {
          listener.addError(entry.error!);
          listener.close();
        }
        if (identical(_activeFeeds[key], entry)) _activeFeeds.remove(key);
        unawaited(entry.subscription?.cancel());
        return;
      }
      entry.latest = feed;
      entry.error = null;
      for (final listener in entry.listeners.toList()) {
        listener.add(feed);
      }
    }, onError: (Object error, StackTrace stack) {
      entry.latest = null;
      entry.error = error;
      for (final listener in entry.listeners.toList()) {
        listener.addError(error, stack);
      }
      if (identical(_activeFeeds[key], entry)) _activeFeeds.remove(key);
      unawaited(entry.subscription?.cancel());
      for (final listener in entry.listeners.toList()) {
        listener.close();
      }
    }, onDone: () {
      if (identical(_activeFeeds[key], entry)) _activeFeeds.remove(key);
      for (final listener in entry.listeners.toList()) {
        listener.close();
      }
    });
  });

  // Reads the shop reviews from Firestore.
  Stream<ShopReviewFeed> _watchShopReviews(String barberId) => _reviews
      .where('barberId', isEqualTo: barberId)
      .snapshots(includeMetadataChanges: true).map((snapshot) {
    final reviews = snapshot.docs.where((doc) => !doc.metadata.hasPendingWrites).map((doc) =>
        CustomerReview.fromMap(doc.id, doc.data())).toList();
    reviews.sort((a, b) {
      final byDate = (b.createdAt?.millisecondsSinceEpoch ?? 0)
          .compareTo(a.createdAt?.millisecondsSinceEpoch ?? 0);
      return byDate == 0 ? a.id.compareTo(b.id) : byDate;
    });
    return ShopReviewFeed(List.unmodifiable(reviews),
        isCached: snapshot.metadata.isFromCache || snapshot.metadata.hasPendingWrites);
  });

  // Listens to the review for a single completed appointment.
  Stream<DocumentSnapshot<Map<String, dynamic>>> watchBookingReview(String id) =>
      _reviews.doc(id).snapshots(includeMetadataChanges: true);

  User _verifiedUser() {
    final user = _auth.currentUser;
    if (user == null || !user.emailVerified) {
      throw const ReviewException('Sign in with a verified account first.');
    }
    return user;
  }

  CustomerAppointment _completed(String id, Map<String, dynamic>? data, String uid) {
    if (data == null || data['customerId'] != uid) {
      throw const ReviewException('This appointment is not available for your account.');
    }
    if (data['status'] != 'completed') {
      throw const ReviewException('You can only review a completed appointment.');
    }
    return CustomerAppointment.fromMap(id, data);
  }

  // Never trust a barber name, shop ID or status passed from a screen.
  Future<ReviewTarget> loadTarget(String id) async {
    final user = _verifiedUser();
    const server = GetOptions(source: Source.server);
    final booking = await _db.collection('bookings').doc(id).get(server);
    final appointment = _completed(id, booking.data(), user.uid);
    final doc = await _reviews.doc(id).get(server);
    if (_auth.currentUser?.uid != user.uid) {
      throw const ReviewException('Your account changed. Open the appointment again.');
    }
    return ReviewTarget(appointment, doc.exists
        ? CustomerReview.fromMap(doc.id, doc.data()!) : null);
  }

  // My Reviews reads the customer's bookings first, not everybody's reviews.
  Future<List<ReviewTarget>> loadMyReviews() async {
    final user = _verifiedUser();
    const server = GetOptions(source: Source.server);
    final bookings = await _db.collection('bookings')
        .where('customerId', isEqualTo: user.uid).get(server);
    final results = <ReviewTarget>[];
    for (final doc in bookings.docs) {
      if (doc.data()['status'] != 'completed') continue;
      if (_auth.currentUser?.uid != user.uid) {
        throw const ReviewException('Account changed.');
      }
      final appointment = _completed(doc.id, doc.data(), user.uid);
      final review = await _reviews.doc(doc.id).get(server);
      if (review.exists) {
        results.add(ReviewTarget(appointment,
            CustomerReview.fromMap(review.id, review.data()!)));
      }
    }
    if (_auth.currentUser?.uid != user.uid) {
      throw const ReviewException('Account changed.');
    }
    results.sort((a, b) => (b.review!.createdAt?.millisecondsSinceEpoch ?? 0)
        .compareTo(a.review!.createdAt?.millisecondsSinceEpoch ?? 0));
    return results;
  }

  // Return false if another device already submitted this booking's review.
  // Firestore rules independently enforce the same ownership and status checks.
  Future<bool> submit({required String bookingId, required String customerId,
    required int rating, required String comment}) async {
    final user = _verifiedUser();
    if (user.uid != customerId) {
      throw const ReviewException('Your account changed. Open the appointment again.');
    }
    final text = comment.trim();
    if (rating < 1 || rating > 5 || text.length > 500) {
      throw const ReviewException('Choose 1–5 stars and use at most 500 characters.');
    }
    final booking = _db.collection('bookings').doc(bookingId);
    final review = _reviews.doc(bookingId);
    return _db.runTransaction<bool>((transaction) async {
      final appointment = _completed(bookingId, (await transaction.get(booking)).data(), user.uid);
      final existing = await transaction.get(review);
      if (_auth.currentUser?.uid != user.uid) {
        throw const ReviewException('Your account changed. Open the appointment again.');
      }
      if (existing.exists) return false;
      transaction.set(review, {
        'barberId': appointment.barberId,
        'rating': rating,
        'comment': text,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    });
  }
}

class _SharedReviewFeed {
  final listeners = <MultiStreamController<ShopReviewFeed>>{};
  StreamSubscription<ShopReviewFeed>? subscription;
  ShopReviewFeed? latest;
  Object? error;
}