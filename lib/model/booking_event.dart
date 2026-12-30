// Used by Barber · Alerts and Today.
// Describes a booking change before it becomes a notification.
import 'booking_model.dart';

enum BookingEventType {
  newRequest,

  cancelledByCustomer,
}

class BookingEvent {
  const BookingEvent({required this.type, required this.booking, required this.at});

  final BookingEventType type;

  final BookingModel booking;
  final DateTime at;
}
