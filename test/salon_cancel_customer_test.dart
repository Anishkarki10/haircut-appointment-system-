// US37: what the customer sees after the salon cancels their booking.
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/model/shared/appointment.dart';
import 'package:haircut_appointment_booking_system/screens/customer/customer_notifications_screen.dart';

CustomerAppointment appointment({String status = 'cancelled', String? by, String? reason}) {
  final start = DateTime.utc(2099, 1, 1, 4, 15);
  return CustomerAppointment.fromMap('a1', {
    'customerId': 'c1', 'barberId': 's1', 'barberName': 'Ram', 'shopName': 'Ram Salon',
    'serviceIds': ['haircut'], 'service': 'Haircut', 'price': 500, 'durationMinutes': 30,
    'startTime': start.millisecondsSinceEpoch,
    'endTime': start.add(const Duration(minutes: 30)).millisecondsSinceEpoch,
    'status': status,
    'cancelledBy': ?by,
    'cancelReason': ?reason,
  });
}

void main() {
  test('reads who cancelled and why', () {
    final a = appointment(by: 'salon', reason: 'The barber is ill today.');
    expect(a.cancelledBySalon, isTrue);
    expect(a.cancelReason, 'The barber is ill today.');
  });

  test('older and customer cancellations have no salon reason', () {
    expect(appointment().cancelledBySalon, isFalse);
    expect(appointment().cancelReason, '');
    expect(appointment(status: 'confirmed', by: 'salon').cancelledBySalon, isFalse);
  });

  test('the customer is told the salon cancelled', () {
    final notices = customerNotices([appointment(by: 'salon', reason: 'Closed')],
        reminders: true, changes: true, now: DateTime.utc(2098));
    expect(notices.single.title, 'Booking cancelled by the salon');
    final own = customerNotices([appointment()], reminders: true, changes: true, now: DateTime.utc(2098));
    expect(own.single.title, 'Booking cancelled');
  });

  test('the booking knows its barber chair (0 for older bookings)', () {
    expect(appointment().chair, 0);
    final start = DateTime.utc(2099, 1, 1, 4, 15);
    final withChair = CustomerAppointment.fromMap('a2', {
      'customerId': 'c1', 'barberId': 's1', 'price': 500, 'durationMinutes': 30,
      'startTime': start.millisecondsSinceEpoch,
      'endTime': start.add(const Duration(minutes: 30)).millisecondsSinceEpoch,
      'status': 'confirmed', 'chair': 2,
    });
    expect(withChair.chair, 2);
  });
}
