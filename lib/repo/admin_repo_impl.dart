// Used by Admin · Dashboard and Bookings.
// Reads the Firestore records behind the admin totals and booking checks.
import 'package:cloud_firestore/cloud_firestore.dart';

import '../model/admin_booking.dart';
import '../model/admin_problem_report.dart';
import '../model/admin_stats.dart';
import '../model/barber_schedule_model.dart';
import '../model/booking_slot.dart';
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

  // isLessThanOrEqualTo, so bookings made in the same instant as the last one
  // shown aren't skipped. The view model drops the ones it already has.
  @override
  Future<List<AdminBooking>> recentBookings({DateTime? before, int limit = 30}) async {
    var query = db.collection('bookings').orderBy('createdAt', descending: true);
    if (before != null) {
      query = query.where('createdAt', isLessThanOrEqualTo: Timestamp.fromDate(before));
    }
    final res = await query.limit(limit).get(const GetOptions(source: Source.server));
    return [for (final doc in res.docs) AdminBooking.fromMap(doc.id, doc.data())];
  }

  @override
  Future<AdminBooking?> findBooking(String id) async {
    final doc = await db.collection('bookings').doc(id).get(const GetOptions(source: Source.server));
    final data = doc.data();
    return data == null ? null : AdminBooking.fromMap(doc.id, data);
  }

  // Sorted here: ordering across every customer would need its own index.
  @override
  Future<List<AdminProblemReport>> problemReports() async {
    final res = await db.collectionGroup('problemReports').get(const GetOptions(source: Source.server));
    final reports = [for (final doc in res.docs) AdminProblemReport.fromMap(doc.id, doc.data())];
    final unknown = DateTime(0);
    return reports..sort((a, b) => (b.createdAt ?? unknown).compareTo(a.createdAt ?? unknown));
  }

  @override
  Future<Map<String, AdminReportCustomer>> reportCustomers(Set<String> ids) async {
    final docs = await Future.wait([
      for (final id in ids)
        if (id.isNotEmpty) db.collection('users').doc(id).get(const GetOptions(source: Source.server)),
    ]);
    return {
      for (final doc in docs)
        if (doc.data() != null) doc.id: AdminReportCustomer.fromMap(doc.data()!),
    };
  }

  @override
  Future<void> setReportSorted(AdminProblemReport report, bool sorted) {
    return db
        .collection('users')
        .doc(report.customerId)
        .collection('problemReports')
        .doc(report.id)
        .update({'resolvedAt': sorted ? FieldValue.serverTimestamp() : FieldValue.delete()});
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

  // The booking and its chair-day lock change together, like a salon cancel.
  @override
  Future<void> cancelBooking(AdminBooking booking, String reason, {Set<int> keepBlocks = const {}}) async {
    final text = reason.trim();
    if (text.length < AdminBooking.minCancelReason || text.length > AdminBooking.maxCancelReason) {
      throw StateError('Give the customer a short reason.');
    }
    final ref = db.collection('bookings').doc(booking.id);
    await db.runTransaction((transaction) async {
      final data = (await transaction.get(ref)).data();
      if (data == null || data['barberId'] != booking.barberId ||
          data['date'] != booking.date || data['startMinute'] != booking.startMinute) {
        throw StateError('The booking changed. Refresh and try again.');
      }
      if (data['status'] == 'cancelled') return; // already done (a retry)
      final start = data['startTime'];
      if ((data['status'] != 'confirmed' && data['status'] != 'pending') ||
          start is! int || start <= DateTime.now().millisecondsSinceEpoch) {
        throw StateError('Only bookings that have not started can be cancelled.');
      }
      final blocks = data['blocks'];
      if (blocks is! List || blocks.isEmpty || blocks.any((b) => b is! int)) {
        throw StateError('Invalid reservation details.');
      }
      final chair = data['chair'] is int ? data['chair'] as int : 0;
      final day = db
          .collection('bookingDays')
          .doc(booking.barberId)
          .collection('dates')
          .doc(chairDayId(booking.date, chair));
      final occupied = (await transaction.get(day)).data()?['occupied'];
      if (occupied is! List) {
        throw StateError('Reservation data is inconsistent. Refresh and try again.');
      }
      // Free this booking's blocks, except the ones another booking holds.
      final remaining = occupied
          .where((b) => !blocks.contains(b) || keepBlocks.contains(b))
          .toList();
      transaction.update(day, {'occupied': remaining, 'lastBookingId': booking.id});
      transaction.update(ref, {
        'status': 'cancelled',
        'cancelledAt': FieldValue.serverTimestamp(),
        'cancelledBy': 'admin',
        'cancelReason': text,
      });
    });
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
