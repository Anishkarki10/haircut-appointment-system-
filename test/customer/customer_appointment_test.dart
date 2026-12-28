// Tests the customer appointment behaviour and expected results.
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/model/shared/appointment.dart';
import 'package:haircut_appointment_booking_system/model/customer/booking/customer_booking_selection.dart';
import 'package:haircut_appointment_booking_system/model/shared/shop_model.dart';

void main() {
  final now = DateTime.utc(2026, 12, 14, 5);
  const services = ['haircut', 'hair_wash'];

  CustomerAppointment booking(String id, DateTime start, String status) {
    final end = start.add(const Duration(minutes: 45));
    return CustomerAppointment.fromMap(id, {
      'customerId': 'customer',
      'barberId': 'a',
      'serviceIds': services,
      'service': 'Haircut, Hair wash',
      'price': 650,
      'durationMinutes': 45,
      'startTime': start.millisecondsSinceEpoch,
      'endTime': end.millisecondsSinceEpoch,
      'status': status,
      'notes': 'Trim the sides',
    });
  }

  ShopModel shop(String id, List<String> menu, {bool open = true}) {
    return ShopModel.fromFirestore(id, {
      'shopName': 'Shop $id',
      'services': menu,
      'acceptingClients': open,
    });
  }

  test('upcoming and past visits appear in the correct order', () {
    final bookings = [
      booking('later', DateTime.utc(2026, 12, 15), 'confirmed'),
      booking('next', DateTime.utc(2026, 12, 14, 6), 'pending'),
      booking('ongoing', DateTime.utc(2026, 12, 14, 4, 50), 'confirmed'),
      booking('past', DateTime.utc(2026, 12, 13), 'confirmed'),
      booking('cancelled', DateTime.utc(2026, 12, 14, 7), 'cancelled'),
    ];

    final upcoming = appointmentsForTab(bookings, past: false, now: now);
    final past = appointmentsForTab(bookings, past: true, now: now);

    // Check the result against what this test expects.
    expect(upcoming.map((visit) => visit.id), ['ongoing', 'next', 'later']);
    expect(past.map((visit) => visit.id), ['cancelled', 'past']);
  });

  test('only a completed visit can be booked again', () {
    final yesterday = DateTime.utc(2026, 12, 13);
    final old = booking('old', yesterday, 'confirmed');

    expect(old.isUpcoming(now), isFalse);
    expect(old.statusLabel, 'Confirmed');
    expect(old.canRepeat, isFalse);
    expect(booking('done', yesterday, 'completed').canRepeat, isTrue);
    expect(booking('missed', yesterday, 'noShow').canRepeat, isFalse);
  });

  test('history shows Nepal time and the original booking details', () {
    final start = DateTime.utc(2026, 12, 13, 19);
    final visit = booking('visit', start, 'completed');

    expect(visit.dateLabel, '14 Dec 2026');
    expect(visit.timeLabel, '12:45 AM – 1:30 AM');
    expect(visit.serviceLabel, 'Haircut, Hair wash');
    expect(visit.price, 650);
    expect(visit.notes, 'Trim the sides');
  });

  group('Book again', () {
    late CustomerBookingSelection selection;

    // Prepare the test data before running the checks.
    setUp(() {
      selection = CustomerBookingSelection(preferredBarberId: 'a');
    });

    test('keeps the barber and uses current prices', () {
      selection.replaceShops([shop('a', services), shop('b', ['haircut'])]);

      final warning = selection.prefillServices(services);

      expect(warning, isNull);
      expect(selection.barberId, 'a');
      expect(selection.serviceIds, services);
      expect(selection.totalPrice, 700);
      expect(selection.totalMinutes, 45);
      expect(selection.canContinue, isTrue);
    });

    test('suggests another barber when the menu changes', () {
      selection.replaceShops([shop('a', ['haircut']), shop('b', services)]);

      final warning = selection.prefillServices(services);

      expect(warning, isNotNull);
      expect(selection.barberId, isNull);
      expect(selection.candidateBarbers.single.placeId, 'b');
    });

    test('rejects unavailable, unknown and duplicate services', () {
      final closed = shop('a', services, open: false);
      final alternative = shop('b', ['haircut']);
      expect(selection.replaceShops([closed, alternative]), isNotNull);

      expect(selection.prefillServices(services), isNotNull);
      expect(selection.serviceIds, isEmpty);
      expect(selection.canContinue, isFalse);
      expect(selection.prefillServices(['obsolete']), isNotNull);
      expect(selection.canContinue, isFalse);
      expect(selection.prefillServices(['haircut', 'haircut']), isNotNull);
      expect(selection.canContinue, isFalse);
    });
  });
}
