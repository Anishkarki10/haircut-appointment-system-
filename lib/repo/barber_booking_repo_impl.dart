import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../model/barber_booking_model.dart';
import 'barber_booking_repo.dart';

class BarberBookingRepoImpl implements BarberBookingRepo {
  final db = FirebaseFirestore.instance;

  late final CollectionReference<Map<String, dynamic>> collection = db.collection('bookings');

  // firestore.rules only lets a barber read bookings with their own barberId,
  // so the query must filter on barberId.
  @override
  Future<List<BarberBookingModel>> getBookingsByDate(String barberId, String date) async {
    final res = await collection
        .where('barberId', isEqualTo: barberId)
        .where('date', isEqualTo: date)
        .get();
    final List<BarberBookingModel> allBookings = [];

    for (int i = 0; i < res.docs.length; i++) {
      allBookings.add(BarberBookingModel.fromMap(res.docs[i].id, res.docs[i].data()));
    }

    // Earliest booking first.
    allBookings.sort((a, b) => a.startMinute.compareTo(b.startMinute));
    return allBookings;
  }

  // One query for the next days. Firestore allows up to 30 values in
  // whereIn, and barberId + date equality needs no extra index.
  @override
  Future<List<BarberBookingModel>> getBookingsForDates(String barberId, List<String> dates) async {
    if (dates.isEmpty) return [];
    final res = await collection
        .where('barberId', isEqualTo: barberId)
        .where('date', whereIn: dates.take(30).toList())
        .get();
    final List<BarberBookingModel> allBookings = [];

    for (int i = 0; i < res.docs.length; i++) {
      allBookings.add(BarberBookingModel.fromMap(res.docs[i].id, res.docs[i].data()));
    }

    // Earliest day first, then earliest time.
    allBookings.sort((a, b) {
      final byDate = a.date.compareTo(b.date);
      return byDate != 0 ? byDate : a.startMinute.compareTo(b.startMinute);
    });
    return allBookings;
  }
  // Check the latest booking in a transaction before changing its status.
  @override
  Future<void> updateStatus(BarberBookingModel booking, String status) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid != booking.barberId) {
      throw StateError('Sign in to the assigned barber account.');
    }
    if (status != 'completed' && status != 'noShow') {
      throw StateError('Unsupported booking status.');
    }
    final ref = collection.doc(booking.id);
    final date = booking.date;
    final startMinute = booking.startMinute;
    await db.runTransaction((transaction) async {
      final data = (await transaction.get(ref)).data();
      if (data == null || data['barberId'] != uid ||
          data['date'] != date || data['startMinute'] != startMinute) {
        throw StateError('The booking changed. Refresh and try again.');
      }
      if (FirebaseAuth.instance.currentUser?.uid != uid) {
        throw StateError('Account changed.');
      }
      if (data['status'] == status) return;
      final start = data['startTime'];
      if (data['status'] != 'confirmed' || start is! int ||
          start > DateTime.now().millisecondsSinceEpoch) {
        throw StateError('Only started, confirmed bookings can be updated.');
      }
      transaction.update(ref, {'status': status});
    });
  }
}