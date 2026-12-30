// US37: what the customer sees after the salon cancels their booking.
// Tests the salon cancel customer behaviour and expected results.
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/model/appointment.dart';
import 'package:haircut_appointment_booking_system/model/customer_notification.dart';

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
    // Check the result against what this test expects.
    expect(a.cancelledBySalon, isTrue);
    expect(a.cancelReason, 'The barber is ill today.');
  });

  test('older and customer cancellations have no salon reason', () {
    expect(appointment().cancelledBySalon, isFalse);
    expect(appointment().cancelReason, '');
    expect(appointment(status: 'confirmed', by: 'salon').cancelledBySalon, isFalse);
  });

  test('US85: a booking cancelled by KapalTime asks the customer to rebook', () {
    final a = appointment(by: 'admin', reason: 'Double booked');
    expect(a.needsRebooking, isTrue);
    final notice = bookingNotice(a, DateTime.utc(2098));
    expect(notice?.title, 'Booking cancelled by KapalTime');
    expect(notice?.message, contains('Reason: Double booked'));
    expect(notice?.message, contains('Please rebook at another time.'));
    expect(appointment(by: 'salon').needsRebooking, isTrue);
    expect(appointment().needsRebooking, isFalse); // the customer's own choice
  });

  test('the customer is told the salon cancelled', () {
    final notice = bookingNotice(appointment(by: 'salon', reason: 'Closed'), DateTime.utc(2098));
    expect(notice?.title, 'Booking cancelled by the salon');
    final own = bookingNotice(appointment(), DateTime.utc(2098));
    expect(own?.title, 'Booking cancelled');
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