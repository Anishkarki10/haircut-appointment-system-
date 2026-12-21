import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/model/customer/customer_booking_slot.dart';
import 'package:haircut_appointment_booking_system/utils/customer/customer_booking_calendar.dart';
import 'package:haircut_appointment_booking_system/model/customer/customer_shop_model.dart';

void main() {
  test('rescheduling keeps the booked description, price and duration', () {
    final shop = ShopModel(placeId: 'a', name: 'Salon', address: 'Boudha',
        latitude: 27.72, longitude: 85.36, services: ['haircut']);
    final slot = CustomerBookingSlot(barber: shop, date: DateTime.utc(2027, 2, 2),
        startMinute: 600, serviceMinutes: 45);
    final draft = CustomerSlotDraft(slot: slot, serviceIds: ['haircut'], bookedMinutes: 45);
    final event = bookingCalendarEvent(draft, 'move123',
        bookedServices: 'Original trim', price: 850);
    expect(event.description, contains('Original trim'));
    expect(event.description, contains('Rs. 850'));
    expect(event.description, contains('move123'));
    expect(event.endDate.difference(event.startDate), const Duration(minutes: 45));
  });

  test('Calendar event preserves Nepal appointment instant and actual duration', () {
    final shop = ShopModel(placeId: 'b1', name: 'Demo shop', address: 'Boudha',
        latitude: 27.7, longitude: 85.3, services: ['haircut', 'hair_wash']);
    final slot = CustomerBookingSlot(barber: shop, date: DateTime.utc(2027, 1, 2),
        startMinute: 600, serviceMinutes: 45);
    final draft = CustomerSlotDraft(slot: slot, serviceIds: ['haircut', 'hair_wash']);
    final event = bookingCalendarEvent(draft, 'reference');
    expect(event.title, 'KapalTime - Demo shop');
    expect(event.location, 'Boudha');
    expect(event.startDate.toUtc(), DateTime.utc(2027, 1, 2, 4, 15));
    expect(event.endDate.difference(event.startDate), const Duration(minutes: 45));
    expect(event.description, contains('Rs. 700'));
    expect(event.description, contains('reference'));
    expect(slot.reservedUntil.difference(slot.startTime), const Duration(hours: 1));
  });
}