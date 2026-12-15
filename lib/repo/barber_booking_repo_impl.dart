import 'package:cloud_firestore/cloud_firestore.dart';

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
}
