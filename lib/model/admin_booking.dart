// Used by Admin · Bookings.
// Reads the appointment details used to check booking status.
// One booking as the admin sees it: any salon, any customer.
import 'package:cloud_firestore/cloud_firestore.dart';

import '../utils/booking_number.dart';

class AdminBooking {
  const AdminBooking({
    required this.id,
    required this.shopName,
    required this.customerName,
    required this.service,
    required this.price,
    required this.date,
    required this.startMinute,
    required this.status,
    this.walkIn = false,
    this.customerId = '',
    this.customerPhone = '',
    this.barberId = '',
    this.chair = 0,
    this.durationMinutes = 30,
    this.blocks = const [],
    this.createdAt,
    this.cancelledAt,
    this.cancelledBy = '',
    this.cancelReason = '',
    this.barberName = '',
    this.notes = '',
  });

  final String id;
  final String customerId;
  final String customerPhone;
  final String shopName;
  final String customerName;
  final String service;
  final int price;
  final String date; // 'yyyy-MM-dd' in Nepal time
  final int startMinute; // minutes after midnight
  final String status; // pending, confirmed, completed, noShow, cancelled
  final bool walkIn;
  // Which salon and chair, how long, and the 30-minute blocks it holds
  // (US #44: two active bookings on one chair must not share time).
  final String barberId;
  final int chair;
  final int durationMinutes;
  final List<int> blocks;
  final DateTime? createdAt; // when it was booked
  final DateTime? cancelledAt;
  final String cancelledBy; // 'salon', 'admin', or '' for the customer
  final String cancelReason;
  final String barberName; // the barber on that chair, if the salon named them
  final String notes;

  String get number => bookingNumber(id);

  int get endMinute => startMinute + durationMinutes;

  // Same limits as a salon's cancel reason (firestore.rules).
  static const minCancelReason = 3;
  static const maxCancelReason = 200;

  // Still taking up the chair: not cancelled, missed or finished.
  bool get isActive => status == 'confirmed' || status == 'pending';

  // 780 -> 1:00 PM
  static String timeLabel(int minutes) {
    final hour = (minutes ~/ 60) % 24;
    final minute = (minutes % 60).toString().padLeft(2, '0');
    final shown = hour % 12 == 0 ? 12 : hour % 12;
    return '$shown:$minute ${hour < 12 ? 'AM' : 'PM'}';
  }

  String get startLabel => timeLabel(startMinute);

  // 1:00 PM – 1:45 PM
  String get timeRange => '${timeLabel(startMinute)} – ${timeLabel(endMinute)}';

  // Who cancelled, or '' when the booking wasn't cancelled.
  String get cancelledByLabel => status != 'cancelled'
      ? ''
      : switch (cancelledBy) {
          'salon' => 'the salon',
          'admin' => 'KapalTime',
          _ => 'the customer',
        };

  String get statusLabel => labelOf(status);

  static String labelOf(String status) => switch (status) {
        'pending' => 'Pending',
        'completed' => 'Completed',
        'noShow' => 'No-show',
        'cancelled' => 'Cancelled',
        _ => 'Confirmed',
      };

  // Search by booking number or reference, customer, phone or salon.
  bool matches(String query) {
    final text = query.trim().toLowerCase();
    if (text.isEmpty) return true;
    final code = text.replaceAll('#', '').replaceAll(' ', '');
    return number.toLowerCase().contains(code) ||
        id.toLowerCase() == code ||
        customerName.toLowerCase().contains(text) ||
        shopName.toLowerCase().contains(text) ||
        customerPhone.replaceAll(' ', '').contains(code);
  }

  static DateTime? readTime(Object? saved) => saved is Timestamp ? saved.toDate() : null;

  factory AdminBooking.fromMap(String id, Map<String, dynamic> map) {
    return AdminBooking(
      id: id,
      shopName: map['shopName'] as String? ?? 'Salon',
      customerName: map['customerName'] as String? ?? 'Customer',
      service: map['service'] as String? ?? '',
      price: (map['price'] as num?)?.toInt() ?? 0,
      date: map['date'] as String? ?? '',
      startMinute: (map['startMinute'] as num?)?.toInt() ?? 0,
      status: map['status'] as String? ?? 'confirmed',
      walkIn: map['walkIn'] == true,
      customerId: map['customerId'] as String? ?? '',
      customerPhone: map['customerPhone'] as String? ?? '',
      barberId: map['barberId'] as String? ?? '',
      chair: (map['chair'] as num?)?.toInt() ?? 0,
      durationMinutes: (map['durationMinutes'] as num?)?.toInt() ?? 30,
      blocks: [
        for (final b in (map['blocks'] as List? ?? const []))
          if (b is num) b.toInt(),
      ],
      createdAt: readTime(map['createdAt']),
      cancelledAt: readTime(map['cancelledAt']),
      cancelledBy: map['cancelledBy'] as String? ?? '',
      cancelReason: map['cancelReason'] as String? ?? '',
      barberName: map['assignedBarberName'] as String? ?? '',
      notes: map['notes'] as String? ?? '',
    );
  }
}
