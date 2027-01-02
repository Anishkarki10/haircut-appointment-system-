import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:haircut_appointment_booking_system/model/admin_booking.dart';
import 'package:haircut_appointment_booking_system/utils/admin_dates.dart';
import 'package:haircut_appointment_booking_system/utils/booking_number.dart';

void main() {
  test('US87: a booking number is short and comes from the id', () {
    expect(bookingNumber('aB3dE9xxxxxxxxxxxxxx'), 'KT-AB3DE9');
    expect(bookingNumber('ab'), 'KT-AB');
    expect(isBookingReference(' aB3dE9xxxxxxxxxxxxxx '), isTrue);
    expect(isBookingReference('KT-AB3DE9'), isFalse);
  });

  test('US87: reads when it was booked and who cancelled it', () {
    final booked = DateTime.utc(2026, 12, 24, 9, 5);
    final b = AdminBooking.fromMap('aB3dE9xxxxxxxxxxxxxx', {
      'status': 'cancelled',
      'cancelledBy': 'admin',
      'cancelReason': 'Double booked',
      'createdAt': Timestamp.fromDate(booked),
      'assignedBarberName': 'Hari',
    });
    expect(b.createdAt!.toUtc(), booked);
    expect(b.cancelledByLabel, 'KapalTime');
    expect(b.cancelReason, 'Double booked');
    expect(b.barberName, 'Hari');
    expect(AdminBooking.fromMap('x', {'status': 'cancelled'}).cancelledByLabel, 'the customer');
    expect(AdminBooking.fromMap('x', {'status': 'confirmed'}).cancelledByLabel, '');
  });

  test('US87: matches by number, reference, customer, phone or salon', () {
    final b = AdminBooking.fromMap('aB3dE9xxxxxxxxxxxxxx',
        {'customerName': 'Sita Rai', 'customerPhone': '98 4100 0000', 'shopName': 'Fade Lab'});
    for (final q in ['', 'kt-ab3d', '#KT-AB3DE9', 'aB3dE9xxxxxxxxxxxxxx', 'sita', '984100', 'fade lab']) {
      expect(b.matches(q), isTrue, reason: q);
    }
    expect(b.matches('hari'), isFalse);
  });

  test('admin dates are in Nepal time', () {
    // 18:30 UTC is already 12:15 AM the next day in Nepal.
    expect(adminTimestampLabel(DateTime.utc(2026, 12, 24, 18, 30)), '25 Dec 2026, 12:15 AM');
    expect(adminDayLabel('2026-12-24'), 'Thu 24 Dec 2026');
  });
}
