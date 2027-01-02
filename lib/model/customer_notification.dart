// Used by Customer · Notifications.
// Holds the message and booking information needed when an alert is opened.
// Stores a notification and prepares labels and reminder times from bookings.
import 'appointment.dart';

// These are the four notifications types shown in Settings.
enum CustomerNotificationType { reminder, confirmation, change, review }

class CustomerNotice {
  CustomerNotice({
    required this.id, required this.appointmentId, required this.type,
    required this.title, required this.message, required this.receivedAt,
    this.read = false, this.dismissed = false,
  });

  final String id, appointmentId, title, message;
  final CustomerNotificationType type;
  final DateTime receivedAt;
  bool read, dismissed;

  factory CustomerNotice.fromMap(Map<String, dynamic> map) => CustomerNotice(
    id: map['id'] as String,
    appointmentId: map['appointmentId'] as String,
    type: CustomerNotificationType.values.byName(map['type'] as String),
    title: map['title'] as String,
    message: map['message'] as String,
    receivedAt: DateTime.parse(map['receivedAt'] as String),
    read: map['read'] == true,
    dismissed: map['dismissed'] == true,
  );

  // Converts the local model to the map used when saving data.
  Map<String, dynamic> toMap() => {
    'id': id, 'appointmentId': appointmentId, 'type': type.name,
    'title': title, 'message': message,
    'receivedAt': receivedAt.toIso8601String(),
    'read': read, 'dismissed': dismissed,
  };
}

// Builds the appointment information used in a notification.
String appointmentNotificationText(CustomerAppointment booking) =>
    '${booking.shopName.isEmpty ? 'Barbershop' : booking.shopName}'
        '\n${booking.dateLabel} · ${booking.timeLabel}';

// Calculates when the reminder should be shown.
DateTime appointmentReminderTime(CustomerAppointment booking) =>
    booking.startTime.subtract(const Duration(hours: 24));

// Creates a consistent reminder ID for the appointment.
String appointmentReminderId(CustomerAppointment booking) =>
    '${booking.id}:reminder:${booking.startTime.millisecondsSinceEpoch}';

// Checks if the booking still needs an appointment reminder.
bool hasUpcomingReminder(CustomerAppointment booking, DateTime now) =>
    booking.status == 'confirmed' && booking.startTime.isAfter(now);

// Remember the booking details so an unchanged snapshot cannot send another alert.
String bookingNotificationState(CustomerAppointment booking) => [
  booking.status, booking.startTime.millisecondsSinceEpoch,
  booking.endTime.millisecondsSinceEpoch, booking.chair,
  booking.assignedBarberName ?? '', booking.serviceIds.join(','),
  booking.price,
].join('|');

CustomerNotice? bookingNotice(CustomerAppointment booking, DateTime now,
    {String? previous}) {
  final current = bookingNotificationState(booking);
  if (previous == current) return null;
  final oldStatus = previous?.split('|').first;
  var title = '';
  var type = CustomerNotificationType.change;
  var date = now;
  var details = appointmentNotificationText(booking);

  if (booking.status == 'confirmed' && oldStatus != 'confirmed') {
    title = 'Booking confirmed';
    type = CustomerNotificationType.confirmation;
    date = previous == null ? booking.createdAt ?? now : now;
  } else if (booking.status == 'cancelled') {
    title = booking.cancelledBySalon
        ? (oldStatus == 'pending' ? 'Booking declined by the salon' : 'Booking cancelled by the salon')
        : booking.cancelledByAdmin ? 'Booking cancelled by KapalTime' : 'Booking cancelled';
    if (oldStatus == 'pending' && booking.cancelledBySalon) {
      type = CustomerNotificationType.confirmation;
    }
    if (booking.cancelReason.isNotEmpty) details += '\nReason: ${booking.cancelReason}';
    // US #85: another booking kept this time, so ask the customer to pick a new one.
    if (booking.cancelledByAdmin) details += '\nPlease rebook at another time.';
    date = booking.cancelledAt ?? now;
  } else if (previous != null &&
      (booking.status == 'confirmed' || booking.status == 'pending')) {
    title = 'Appointment changed';
    final old = previous.split('|');
    final oldStart = old.length > 1 ? int.tryParse(old[1]) : null;
    if (oldStart != null && oldStart != booking.startTime.millisecondsSinceEpoch) {
      final before = DateTime.fromMillisecondsSinceEpoch(oldStart, isUtc: true);
      final day = before.add(const Duration(hours: 5, minutes: 45));
      details += '\nPrevious time: ${day.day}/${day.month}/${day.year}'
          ' · ${CustomerAppointment.nepalClock(before)}';
    }
    details += '\nCurrent services: ${booking.serviceLabel} · ${booking.barberLabel}';
    date = booking.updatedAt ?? now;
  } else {
    return null;
  }

  return CustomerNotice(
    id: '${booking.id}:${date.microsecondsSinceEpoch}:${booking.status}',
    appointmentId: booking.id, type: type, title: title,
    message: details, receivedAt: date,
  );
}