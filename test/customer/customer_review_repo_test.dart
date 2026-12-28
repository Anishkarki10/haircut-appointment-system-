// Tests the customer review repo behaviour and expected results.
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/repo/shared/review_repo.dart';

void main() {
  late FakeFirebaseFirestore fakeFirestore;
  late CustomerReviewRepo repo;

  // Prepare the test data before running the checks.
  setUp(() async {
    fakeFirestore = FakeFirebaseFirestore();
    final user = MockUser(
      uid: 'c1',
      email: 'customer@example.com',
      isEmailVerified: true,
    );
    final auth = MockFirebaseAuth(signedIn: true, mockUser: user);
    repo = CustomerReviewRepo(firestore: fakeFirestore, auth: auth);

    final start = DateTime.utc(2024, 1, 1, 9);
    await fakeFirestore.collection('bookings').doc('visit').set({
      'customerId': 'c1',
      'barberId': 'b1',
      'status': 'completed',
      'price': 500,
      'durationMinutes': 30,
      'startTime': start.millisecondsSinceEpoch,
      'endTime': start.add(const Duration(minutes: 30)).millisecondsSinceEpoch,
    });
  });

  Future<bool> submitReview(int rating) {
    return repo.submit(
      bookingId: 'visit',
      customerId: 'c1',
      rating: rating,
      comment: 'Great haircut',
    );
  }

  test('submit saves a review for a completed booking', () async {
    final result = await submitReview(5);

    final saved = await fakeFirestore.collection('verifiedReviews').doc('visit').get();
    // Check the result against what this test expects.
    expect(result, isTrue);
    expect(saved['barberId'], 'b1');
    expect(saved['rating'], 5);
    expect(saved['comment'], 'Great haircut');
  });

  test('a confirmed booking cannot be reviewed yet', () async {
    await fakeFirestore.collection('bookings').doc('visit').update({
      'status': 'confirmed',
    });

    await expectLater(submitReview(4), throwsA(isA<ReviewException>()));
    final saved = await fakeFirestore.collection('verifiedReviews').get();
    expect(saved.docs, isEmpty);
  });

  test('a duplicate review cannot overwrite the original rating', () async {
    await submitReview(5);

    final result = await submitReview(2);

    expect(result, isFalse);
    final saved = await fakeFirestore.collection('verifiedReviews').doc('visit').get();
    expect(saved['rating'], 5);
  });

  test('ratings outside one to five stars are rejected', () async {
    await expectLater(submitReview(0), throwsA(isA<ReviewException>()));
    await expectLater(submitReview(6), throwsA(isA<ReviewException>()));
  });

  test('My Reviews only returns reviews for my completed bookings', () async {
    await submitReview(5);
    await fakeFirestore.collection('bookings').doc('other').set({
      'customerId': 'c2',
      'barberId': 'b1',
      'status': 'completed',
    });
    await fakeFirestore.collection('verifiedReviews').doc('other').set({
      'barberId': 'b1', 'rating': 1, 'comment': 'Other customer',
    });
    final results = await repo.loadMyReviews();
    expect(results.length, 1);
    expect(results.single.appointment.id, 'visit');
    expect(results.single.review?.rating, 5);
  });

  test('My Reviews is empty before the first review', () async {
    expect(await repo.loadMyReviews(), isEmpty);
  });

  test('five and four stars give an average of 4.5', () {
    final reviews = ShopReviewFeed(const [
      CustomerReview(id: 'a', rating: 5, comment: 'Great', createdAt: null),
      CustomerReview(id: 'b', rating: 4, comment: 'Good', createdAt: null),
    ], isCached: false);

    expect(reviews.count, 2);
    expect(reviews.average, 4.5);
  });
}