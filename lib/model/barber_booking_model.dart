// Used by Barber · Appointments.
// Reads the customer and service details for a booking.
import 'package:cloud_firestore/cloud_firestore.dart';

// One customer booking, as the salon sees it on the Today tab.
// The customer booking screen saves these in Firestore "bookings".
class BarberBookingModel {
  String id;
  String barberId;
  String customerId; // the salon's own id for walk-ins
  String customerName;
  String customerPhone;
  String service;
  List<String> serviceIds; // the services booked, for checks (read only)
  int price;
  String date; // 'yyyy-MM-dd' in Nepal time
  int startMinute; // minutes after midnight, e.g. 13:00 = 780
  int durationMinutes;
  String status; // pending, confirmed, completed, noShow, cancelled
  bool walkIn; // added by the salon for someone at the door
  int chair; // which barber's chair (0 for bookings made before chairs)
  String notes; // what the customer wrote when booking
  // When it was booked, cancelled or moved (saved by the server). Older
  // bookings may not have them.
  DateTime? createdAt;
  DateTime? cancelledAt;
  DateTime? updatedAt;
  // US37: who cancelled ('salon', or '' for the customer) and the salon's reason.
  String cancelledBy;
  String cancelReason;
  static const minCancelReason = 3;
  static const maxCancelReason = 200;

  BarberBookingModel({
    required this.id,
    required this.barberId,
    this.customerId = '',
    required this.customerName,
    this.customerPhone = '',
    required this.service,
    this.serviceIds = const [],
    required this.price,
    required this.date,
    required this.startMinute,
    required this.durationMinutes,
    required this.status,
    this.walkIn = false,
    this.chair = 0,
    this.notes = '',
    this.createdAt,
    this.cancelledAt,
    this.updatedAt,
    this.cancelledBy = '',
    this.cancelReason = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'barberId': barberId,
      'customerId': customerId,
      'customerName': customerName,
      'customerPhone': customerPhone,
      'service': service,
      'price': price,
      'date': date,
      'startMinute': startMinute,
      'durationMinutes': durationMinutes,
      'status': status,
      'walkIn': walkIn,
      'notes': notes,
    };
  }

  factory BarberBookingModel.fromMap(String id, Map<String, dynamic> map) {
    return BarberBookingModel(
      id: id,
      barberId: map['barberId'] as String? ?? '',
      customerId: map['customerId'] as String? ?? '',
      customerName: map['customerName'] as String? ?? 'Customer',
      customerPhone: map['customerPhone'] as String? ?? '',
      service: map['service'] as String? ?? '',
      serviceIds: [for (final id in (map['serviceIds'] as List? ?? const [])) id.toString()],
      price: map['price'] as int? ?? 0,
      date: map['date'] as String? ?? '',
      startMinute: map['startMinute'] as int? ?? 0,
      durationMinutes: map['durationMinutes'] as int? ?? 30,
      status: map['status'] as String? ?? 'confirmed',
      walkIn: map['walkIn'] == true,
      chair: map['chair'] is int ? map['chair'] as int : 0,
      notes: map['notes'] as String? ?? '',
      createdAt: readTime(map['createdAt']),
      cancelledAt: readTime(map['cancelledAt']),
      updatedAt: readTime(map['updatedAt']),
      cancelledBy: map['cancelledBy'] as String? ?? '',
      cancelReason: map['cancelReason'] as String? ?? '',
    );
  }

  // A Firestore time, or null when it is missing or still being saved.
  static DateTime? readTime(Object? value) {
    if (value is Timestamp) return value.toDate();
    return null;
  }
}
