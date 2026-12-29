// Used by Barber · Booking Alerts.
// Holds the booking change shown in an alert.
import 'barber_booking_model.dart';

// US36: something a customer did that the salon should know about.
// Alerts are worked out from the salon's bookings, so nothing extra is saved.
class BarberAlert {
  static const newBooking = 'new';
  static const cancelled = 'cancelled';
  static const moved = 'moved';

  final String type; // new, cancelled or moved
  final BarberBookingModel booking;
  final DateTime at; // when the customer did it

  BarberAlert({required this.type, required this.booking, required this.at});

  String get title {
    if (type == cancelled) return 'Booking cancelled';
    if (type == moved) return 'Booking moved';
    return 'New booking';
  }

  // "Sita Shrestha · Haircut · Sat 26 Dec at 10:00"
  String get message {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final d = DateTime.tryParse(booking.date);
    final time = '${(booking.startMinute ~/ 60).toString().padLeft(2, '0')}:'
        '${(booking.startMinute % 60).toString().padLeft(2, '0')}';
    final when = d == null ? '${booking.date} at $time' : '${days[d.weekday - 1]} ${d.day} ${months[d.month - 1]} at $time';
    return '${booking.customerName} · ${booking.service} · $when';
  }
}

// Every alert in these bookings, newest first. Walk-ins are added by the
// salon itself, so they never make an alert.
List<BarberAlert> alertsFromBookings(List<BarberBookingModel> bookings) {
  final List<BarberAlert> alerts = [];
  for (final b in bookings) {
    if (b.walkIn) continue;
    if (b.createdAt != null) {
      alerts.add(BarberAlert(type: BarberAlert.newBooking, booking: b, at: b.createdAt!));
    }
    if (b.status == 'cancelled' && b.cancelledAt != null) {
      alerts.add(BarberAlert(type: BarberAlert.cancelled, booking: b, at: b.cancelledAt!));
    } else if (b.updatedAt != null) {
      alerts.add(BarberAlert(type: BarberAlert.moved, booking: b, at: b.updatedAt!));
    }
  }
  alerts.sort((a, b) => b.at.compareTo(a.at));
  return alerts;
}
