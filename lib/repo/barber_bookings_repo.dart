import 'package:cloud_firestore/cloud_firestore.dart';

import '../constants/service_catalog.dart';

/// One customer booking at the salon, as the Today tab needs it.
class BarberDayBooking {
  const BarberDayBooking({
    required this.id,
    required this.customerName,
    required this.service,
    required this.price,
    required this.startMinute,
    required this.durationMinutes,
    required this.status,
  });

  final String id, customerName, service, status;
  final int price;
  final int startMinute; // minutes after midnight, Nepal time
  final int durationMinutes;

  /// Returns null for documents that are missing fields, so one bad booking
  /// can't break the whole day.
  static BarberDayBooking? fromMap(String id, Map<String, dynamic> data) {
    final start = data['startMinute'], minutes = data['durationMinutes'], price = data['price'];
    if (start is! int || minutes is! int || minutes <= 0 || price is! int) return null;
    final ids = (data['serviceIds'] as List?)?.whereType<String>() ?? const <String>[];
    final names = [
      for (final id in ids)
        if (serviceCatalog.where((s) => s.id == id).firstOrNull case final s?) s.name,
    ];
    final saved = data['service'] as String? ?? '';
    return BarberDayBooking(
      id: id,
      customerName: (data['customerName'] as String? ?? '').trim().isEmpty
          ? 'Customer'
          : (data['customerName'] as String).trim(),
      service: names.isNotEmpty ? names.join(', ') : (saved.isEmpty ? 'Haircut' : saved),
      price: price,
      startMinute: start,
      durationMinutes: minutes,
      status: data['status'] as String? ?? 'confirmed',
    );
  }
}

/// Reads the salon's own bookings. firestore.rules lets a barber list only
/// bookings whose barberId is their own uid, so the query must filter on it.
abstract class BarberBookingsRepo {
  /// Live bookings for one Nepal date ('yyyy-MM-dd'), earliest first.
  Stream<List<BarberDayBooking>> watchDay(String barberId, String dateKey);
}

class BarberBookingsRepoImpl implements BarberBookingsRepo {
  BarberBookingsRepoImpl({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  @override
  Stream<List<BarberDayBooking>> watchDay(String barberId, String dateKey) {
    return _db
        .collection('bookings')
        .where('barberId', isEqualTo: barberId)
        .where('date', isEqualTo: dateKey)
        .snapshots()
        .map((snap) => [
              for (final doc in snap.docs) ?BarberDayBooking.fromMap(doc.id, doc.data()),
            ]..sort((a, b) => a.startMinute.compareTo(b.startMinute)));
  }
}
