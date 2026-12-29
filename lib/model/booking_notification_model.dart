// Used by Barber · Alerts.
// Turns a booking event into the notification shown to the barber.
import '../utils/barber_date_format.dart';
import 'booking_event.dart';

class BookingNotificationModel {
  const BookingNotificationModel({
    required this.id,
    required this.bookingId,
    required this.type,
    required this.title,
    required this.message,
    required this.createdAt,
    this.isRead = false,
  });

  factory BookingNotificationModel.fromEvent(BookingEvent e) {
    final b = e.booking;
    final time = formatHhMm(b.startTime);
    return BookingNotificationModel(
      id: '${b.id}-${e.type.name}-${e.at.millisecondsSinceEpoch}',
      bookingId: b.id,
      type: e.type,
      title: switch (e.type) {
        BookingEventType.newRequest => 'New booking request',
        BookingEventType.cancelledByCustomer => 'Booking cancelled',
      },
      message: switch (e.type) {
        BookingEventType.newRequest => '${b.customerName} · ${b.service} at $time',
        BookingEventType.cancelledByCustomer =>
        '${b.customerName} cancelled their $time ${b.service.toLowerCase()}',
      },
      createdAt: e.at,
    );
  }

  final String id;
  final String bookingId;
  final BookingEventType type;
  final String title;
  final String message;
  final DateTime createdAt;
  final bool isRead;

  BookingNotificationModel copyWith({bool? isRead}) => BookingNotificationModel(
    id: id,
    bookingId: bookingId,
    type: type,
    title: title,
    message: message,
    createdAt: createdAt,
    isRead: isRead ?? this.isRead,
  );
}
