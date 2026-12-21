import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/constants/customer/customer_service_catalog.dart';
import 'package:haircut_appointment_booking_system/model/customer/customer_booking_selection.dart';
import 'package:haircut_appointment_booking_system/model/customer/customer_booking_slot.dart';
import 'package:haircut_appointment_booking_system/utils/customer/customer_booking_calendar.dart';
import 'package:haircut_appointment_booking_system/model/customer/customer_shop_model.dart';

// A shop document as saved in Firestore `shops/{barberId}`.
ShopModel shop(List<String> services, {Object? prices}) {
  return ShopModel.fromFirestore('barber1', {
    'shopName': 'Shop', 'address': 'Boudha', 'latitude': 27.72,
    'longitude': 85.36, 'services': services,
    if (prices != null) 'prices': prices,
  });
}

CatalogService service(String id) => serviceCatalog.firstWhere((s) => s.id == id);

void main() {
  test('customers see the barber\'s own haircut price', () {
    final result = shop(['haircut', 'beard'], prices: {'haircut': 800});
    expect(result.prices, {'haircut': 800});
    expect(result.priceOf(service('haircut')), 800);
    expect(result.priceLabel, 'Haircut · Rs. 800');
  });

  test('services without an own price use the catalog price', () {
    final result = shop(['haircut', 'beard'], prices: {'haircut': 800});
    expect(result.priceOf(service('beard')), 250);
  });

  test('"From" uses the cheapest own price when there is no haircut', () {
    expect(shop(['beard', 'hair_wash'], prices: {'beard': 100}).priceLabel, 'From Rs. 100');
    expect(shop(['beard', 'hair_wash'], prices: {'hair_wash': 900}).priceLabel, 'From Rs. 250');
  });

  test('a price for a service the barber does not offer is not shown', () {
    expect(shop(['haircut'], prices: {'beard': 60}).priceLabel, 'Haircut · Rs. 500');
  });

  test('older shops without prices keep catalog prices', () {
    final result = shop(['haircut']);
    expect(result.prices, isEmpty);
    expect(result.priceLabel, 'Haircut · Rs. 500');
  });

  test('bad price data falls back to the catalog price', () {
    final result = shop(['haircut', 'beard'], prices: {'haircut': '800', 'beard': 99.5});
    expect(result.prices, isEmpty);
    expect(result.priceLabel, 'Haircut · Rs. 500');
    expect(shop(['haircut'], prices: [800]).prices, isEmpty);
  });

  // The booking total a customer pays (and the rules check).
  int bookingTotal(ShopModel salon, List<String> ids) => CustomerSlotDraft(
        slot: CustomerBookingSlot(barber: salon, date: DateTime.utc(2027, 1, 2), startMinute: 600, serviceMinutes: 45),
        serviceIds: ids,
      ).price;

  test('booking total uses the salon\'s prices', () {
    final salon = shop(['haircut', 'hair_wash'], prices: {'haircut': 800});
    expect(bookingTotal(salon, ['haircut', 'hair_wash']), 1000); // 800 + catalog 200
  });

  test('booking total at a salon without prices is the catalog total', () {
    expect(bookingTotal(shop(['haircut', 'hair_wash']), ['haircut', 'hair_wash']), 700);
  });

  // Two salons: A charges its own Rs. 800 haircut, B uses the catalog Rs. 500.
  CustomerBookingSelection twoSalons({String? chosen}) {
    final selection = CustomerBookingSelection(preferredBarberId: chosen);
    selection.replaceShops([
      ShopModel.fromFirestore('a', {'shopName': 'A', 'address': 'Boudha', 'latitude': 27.7, 'longitude': 85.3,
        'services': ['haircut', 'beard'], 'prices': {'haircut': 800}, 'acceptingClients': true}),
      ShopModel.fromFirestore('b', {'shopName': 'B', 'address': 'Boudha', 'latitude': 27.7, 'longitude': 85.3,
        'services': ['haircut', 'beard'], 'acceptingClients': true}),
    ]);
    return selection;
  }

  test('a chosen salon shows and totals its own prices', () {
    final selection = twoSalons(chosen: 'a');
    selection.toggleService('haircut');
    selection.toggleService('beard');
    expect(selection.servicePrice(service('haircut')), 800);
    expect(selection.servicePriceVaries(service('haircut')), isFalse);
    expect(selection.totalPrice, 1050);
    expect(selection.totalPriceVaries, isFalse);
  });

  test('with any salon, prices start from the cheapest salon', () {
    final selection = twoSalons();
    selection.toggleService('haircut');
    expect(selection.servicePrice(service('haircut')), 500);
    expect(selection.servicePriceVaries(service('haircut')), isTrue);
    expect(selection.servicePriceVaries(service('beard')), isFalse);
    expect(selection.totalPrice, 500);
    expect(selection.totalPriceVaries, isTrue);
    expect(selection.priceAt(selection.barbers.first), 800);
  });

  test('switching salon changes the total', () {
    final selection = twoSalons();
    selection.toggleService('haircut');
    selection.selectBarber('a');
    expect(selection.totalPrice, 800);
    selection.selectBarber('b');
    expect(selection.totalPrice, 500);
  });

  test('calendar event shows the salon price, or the kept price after a move', () {
    final salon = shop(['haircut', 'hair_wash'], prices: {'haircut': 800});
    final draft = CustomerSlotDraft(
      slot: CustomerBookingSlot(barber: salon, date: DateTime.utc(2027, 1, 2), startMinute: 600, serviceMinutes: 45),
      serviceIds: ['haircut', 'hair_wash'],
    );
    expect(bookingCalendarEvent(draft, 'ref').description, contains('Rs. 1,000'));
    expect(bookingCalendarEvent(draft, 'ref', price: 700).description, contains('Rs. 700'));
  });
}
