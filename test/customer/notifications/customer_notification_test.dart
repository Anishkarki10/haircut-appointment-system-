// Tests the customer notification behaviour and expected results.
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/model/customer/notifications/customer_notification.dart';
import 'package:haircut_appointment_booking_system/model/shared/appointment.dart';

CustomerAppointment booking(String status, DateTime start, {String by = ''}) {
  return CustomerAppointment.fromMap('visit', {
    'customerId': 'c1',
    'barberId': 'b1',
    'shopName': 'Kapal Salon',
    'barberName': 'Ram',
    'status': status,
    'cancelledBy': by,
    'cancelReason': by == 'salon' ? 'Shop closed' : '',
    'startTime': start.millisecondsSinceEpoch,
    'endTime': start.add(const Duration(minutes: 30)).millisecondsSinceEpoch,
    'price': 500,
    'durationMinutes': 30,
    'serviceIds': ['haircut'],
  });
}

void main() {
  final start = DateTime.utc(2027, 1, 2, 9);
  final now = DateTime.utc(2027, 1, 1, 8);

  test('reminder is due 24 hours before the visit', () {
    final appointment = booking('confirmed', start);
    // Check the result against what this test expects.
    expect(appointmentReminderTime(appointment), DateTime.utc(2027, 1, 1, 9));
    expect(hasUpcomingReminder(appointment, now), isTrue);
  });

  test('cancelled bookings do not have upcoming reminders', () {
    expect(hasUpcomingReminder(booking('cancelled', start), now), isFalse);
  });

  test('pending booking confirmation is a confirmation notifications', () {
    final pending = booking('pending', start);
    final confirmed = booking('confirmed', start);
    final notice = bookingNotice(confirmed, now,
        previous: bookingNotificationState(pending));
    expect(notice?.type, CustomerNotificationType.confirmation);
    expect(notice?.title, 'Booking confirmed');
  });

  test('salon decline includes the cancellation reason', () {
    final pending = booking('pending', start);
    final cancelled = booking('cancelled', start, by: 'salon');
    final notice = bookingNotice(cancelled, now,
        previous: bookingNotificationState(pending));
    expect(notice?.title, 'Booking declined by the salon');
    expect(notice?.message, contains('Shop closed'));
  });

  test('same booking does not make a duplicate notifications', () {
    final appointment = booking('confirmed', start);
    expect(bookingNotice(appointment, now,
        previous: bookingNotificationState(appointment)), isNull);
  });

  test('a changed appointment reports its previous time', () {
    final original = booking('confirmed', start);
    final moved = booking('confirmed', start.add(const Duration(hours: 1)));
    final notice = bookingNotice(moved, now,
        previous: bookingNotificationState(original));
    expect(notice?.type, CustomerNotificationType.change);
    expect(notice?.message, contains('Previous time'));
    expect(appointmentReminderId(original), isNot(appointmentReminderId(moved)));
  });

  test('notice keeps its read and dismissed status when saved', () {
    final original = bookingNotice(booking('confirmed', start), now)!;
    original.read = true;
    original.dismissed = true;
    final saved = CustomerNotice.fromMap(original.toMap());
    expect(saved.id, original.id);
    expect(saved.read, isTrue);
    expect(saved.dismissed, isTrue);
  });
}