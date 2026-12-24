import 'package:cloud_firestore/cloud_firestore.dart';

import '../model/admin_booking.dart';
import '../model/admin_stats.dart';
import '../model/barber_schedule_model.dart';
import 'admin_repo.dart';

// firestore.rules lets admins list users and bookings, and any signed in
// user read shops. Counts are aggregate queries, so no documents are downloaded.
class AdminRepoImpl implements AdminRepo {
  final db = FirebaseFirestore.instance;

  Future<int> count(Query<Map<String, dynamic>> query) async {
    final result = await query.count().get(source: AggregateSource.server);
    return result.count ?? 0;
  }

  @override
  Future<AdminStats> getStats() async {
    final results = await Future.wait([
      count(db.collection('bookings')),
      count(db.collection('shops')),
      count(db.collection('users').where('role', isEqualTo: 'customer')),
    ]);
    return AdminStats(
      totalBookings: results[0],
      registeredShops: results[1],
      registeredUsers: results[2],
    );
  }

  @override
  Future<List<int>> bookingsPerDay(List<String> dates) {
    final bookings = db.collection('bookings');
    return Future.wait([
      for (final date in dates) count(bookings.where('date', isEqualTo: date)),
    ]);
  }

  @override
  Future<AdminAttention> getAttention(String today) async {
    final results = await Future.wait([
      count(db.collection('shops').where('acceptingClients', isEqualTo: false)),
      count(db
          .collection('bookings')
          .where('date', isEqualTo: today)
          .where('status', whereIn: ['cancelled', 'noShow'])),
    ]);
    return AdminAttention(pausedShops: results[0], cancelledToday: results[1]);
  }

  @override
  Future<List<AdminBooking>> bookingsOn(String date) async {
    final res = await db
        .collection('bookings')
        .where('date', isEqualTo: date)
        .get(const GetOptions(source: Source.server));
    final bookings = [
      for (final doc in res.docs) AdminBooking.fromMap(doc.id, doc.data()),
    ];
    bookings.sort((a, b) => a.startMinute.compareTo(b.startMinute));
    return bookings;
  }

  @override
  Future<List<AdminBooking>> noShowsOn(List<String> dates) async {
    if (dates.isEmpty) return [];
    final res = await db
        .collection('bookings')
        .where('date', whereIn: dates.take(30).toList())
        .where('status', isEqualTo: 'noShow')
        .get(const GetOptions(source: Source.server));
    return [for (final doc in res.docs) AdminBooking.fromMap(doc.id, doc.data())];
  }

  // Firestore takes at most 30 values in whereIn, so ask 30 dates at a time.
  // Status is filtered here: a second whereIn would go past Firestore's
  // 30 combined values per query.
  @override
  Future<List<AdminBooking>> activeBookingsOn(List<String> dates) async {
    final bookings = <AdminBooking>[];
    for (var i = 0; i < dates.length; i += 30) {
      final res = await db
          .collection('bookings')
          .where('date', whereIn: dates.skip(i).take(30).toList())
          .get(const GetOptions(source: Source.server));
      for (final doc in res.docs) {
        final booking = AdminBooking.fromMap(doc.id, doc.data());
        if (booking.isActive) bookings.add(booking);
      }
    }
    return bookings;
  }

  // Any signed in user may read schedules (firestore.rules).
  @override
  Future<Map<String, BarberScheduleModel>> schedulesFor(Set<String> barberIds) async {
    final docs = await Future.wait([
      for (final id in barberIds)
        db.collection('schedules').doc(id).get(const GetOptions(source: Source.server)),
    ]);
    return {
      for (final doc in docs)
        if (doc.data() != null) doc.id: BarberScheduleModel.fromMap(doc.id, doc.data()!),
    };
  }
}
