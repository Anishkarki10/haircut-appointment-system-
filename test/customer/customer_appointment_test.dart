import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/model/customer/customer_appointment.dart';
import 'package:haircut_appointment_booking_system/model/customer/customer_booking_selection.dart';
import 'package:haircut_appointment_booking_system/model/customer/customer_shop_model.dart';

CustomerAppointment booking(String id, DateTime start, String status,
    {int price = 650}) => CustomerAppointment.fromMap(id, {
  'customerId': 'customer', 'barberId': 'barber', 'barberName': 'Test Barber',
  'shopName': 'Test Shop', 'serviceIds': ['haircut', 'hair_wash'],
  'service': 'Haircut, Hair wash', 'price': price, 'durationMinutes': 45,
  'startTime': start.millisecondsSinceEpoch,
  'endTime': start.add(const Duration(minutes: 45)).millisecondsSinceEpoch,
  'status': status, 'notes': 'Trim the sides',
});

ShopModel shop(String id, List<String> services, {bool accepting = true}) => ShopModel.fromFirestore(id, {
  'shopName': 'Shop $id', 'barberName': 'Barber $id', 'address': 'Kathmandu',
  'latitude': 27.7, 'longitude': 85.3, 'services': services, 'acceptingClients': accepting,
});

void main() {
  final now = DateTime.utc(2026, 12, 14, 5);
  test('upcoming is sorted soonest first and includes an ongoing visit', () {
    final records = [booking('later', now.add(const Duration(days: 1)), 'confirmed'),
      booking('next', now.add(const Duration(hours: 1)), 'pending'),
      booking('ongoing', now.subtract(const Duration(minutes: 10)), 'confirmed'),
      booking('past', now.subtract(const Duration(days: 1)), 'confirmed'),
      booking('cancelled', now.add(const Duration(hours: 2)), 'cancelled')];
    expect(appointmentsForTab(records, past: false, now: now).map((b) => b.id), ['ongoing', 'next', 'later']);
    expect(appointmentsForTab(records, past: true, now: now).map((b) => b.id), ['cancelled', 'past']);
  });
  test('elapsed appointments remain confirmed and cannot be repeated as completed', () {
    final b = booking('old', now.subtract(const Duration(hours: 2)), 'confirmed');
    expect(b.isUpcoming(now), isFalse);
    expect(b.statusLabel, 'Confirmed');
    expect(b.canRepeat, isFalse);
    expect(booking('done', now.subtract(const Duration(days: 1)), 'completed').canRepeat, isTrue);
    expect(booking('no-show', now, 'noShow').canRepeat, isFalse);
  });
  test('history preserves saved price and formats Nepal dates and time', () {
    final b = booking('a', DateTime.utc(2026, 12, 13, 19), 'completed');
    expect(b.dateLabel, '14 Dec 2026');
    expect(b.timeLabel, '12:45 AM – 1:30 AM');
    expect(b.serviceLabel, 'Haircut, Hair wash');
    expect(b.price, 650);
    expect(b.notes, 'Trim the sides');
  });
  test('repeat prefills barber and all services but uses the current price', () {
    final s = CustomerBookingSelection(preferredBarberId: 'a');
    s.replaceShops([shop('a', ['haircut', 'hair_wash']), shop('b', ['haircut'])]);
    expect(s.prefillServices(['haircut', 'hair_wash']), isNull);
    expect(s.barberId, 'a');
    expect(s.serviceIds, ['haircut', 'hair_wash']);
    expect(s.totalPrice, 700);
    expect(s.totalMinutes, 45);
    expect(s.canContinue, isTrue);
  });
  test('changed barber menu permits a compatible alternative with a warning', () {
    final s = CustomerBookingSelection(preferredBarberId: 'a');
    s.replaceShops([shop('a', ['haircut']), shop('b', ['haircut', 'hair_wash'])]);
    expect(s.prefillServices(['haircut', 'hair_wash']), isNotNull);
    expect(s.barberId, isNull);
    expect(s.candidateBarbers.single.placeId, 'b');
  });
  test('unavailable barber or unknown service never fabricates a selection', () {
    final s = CustomerBookingSelection(preferredBarberId: 'a');
    expect(s.replaceShops([shop('a', ['haircut'], accepting: false), shop('b', ['haircut'])]), isNotNull);
    expect(s.prefillServices(['haircut', 'hair_wash']), isNotNull);
    expect(s.canContinue, isFalse);
    expect(s.serviceIds, isEmpty);
    expect(s.prefillServices(['obsolete']), isNotNull);
    expect(s.canContinue, isFalse);
    expect(s.prefillServices(['haircut', 'haircut']), isNotNull);
    expect(s.canContinue, isFalse);
  });
}
