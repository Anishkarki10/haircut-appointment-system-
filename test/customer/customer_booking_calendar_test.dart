// Tests the customer booking calendar behaviour and expected results.
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/model/shared/booking_slot.dart';
import 'package:haircut_appointment_booking_system/utils/customer/booking/customer_booking_calendar.dart';
import 'package:haircut_appointment_booking_system/model/shared/shop_model.dart';

void main() {
  late CustomerBookingSlot slot;

  // Prepare the test data before running the checks.
  setUp(() {
    final shop = ShopModel(
      placeId: 'b1',
      name: 'Demo shop',
      address: 'Boudha',
      latitude: 27.7,
      longitude: 85.3,
      services: ['haircut', 'hair_wash'],
    );
    slot = CustomerBookingSlot(
      barber: shop,
      date: DateTime.utc(2027, 1, 2),
      startMinute: 600, // 10 AM in Nepal
      serviceMinutes: 45,
    );
  });

  test('a rescheduled visit keeps the original service and price', () {
    final draft = CustomerSlotDraft(
      slot: slot,
      serviceIds: ['haircut'],
      bookedMinutes: 45,
    );

    final event = bookingCalendarEvent(
      draft,
      'move123',
      bookedServices: 'Original trim',
      price: 850,
    );

    // Check the result against what this test expects.
    expect(event.description, contains('Original trim'));
    expect(event.description, contains('Rs. 850'));
    expect(event.description, contains('move123'));
    expect(event.endDate.difference(event.startDate).inMinutes, 45);
  });

  test('a 45 minute visit reserves 60 minutes but shows 45 on the calendar', () {
    final draft = CustomerSlotDraft(
      slot: slot,
      serviceIds: ['haircut', 'hair_wash'],
    );

    final event = bookingCalendarEvent(draft, 'reference');

    expect(event.title, 'KapalTime - Demo shop');
    expect(event.location, 'Boudha');
    expect(event.startDate.toUtc(), DateTime.utc(2027, 1, 2, 4, 15));
    expect(event.endDate.difference(event.startDate).inMinutes, 45);
    expect(slot.reservedUntil.difference(slot.startTime).inMinutes, 60);
    expect(event.description, contains('Rs. 700'));
    expect(event.description, contains('reference'));
  });
}
