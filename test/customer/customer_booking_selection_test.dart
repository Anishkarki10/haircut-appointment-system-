// Tests the customer booking selection behaviour and expected results.
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/constants/shared/service_catalog.dart';
import 'package:haircut_appointment_booking_system/model/customer/booking/customer_booking_selection.dart';
import 'package:haircut_appointment_booking_system/model/shared/shop_model.dart';

ShopModel shop(String id, List<String> services, {bool open = true}) {
  return ShopModel.fromFirestore(id, {
    'shopName': 'Shop $id',
    'barberName': 'Barber $id',
    'services': services,
    'acceptingClients': open,
  });
}

void main() {
  late CustomerBookingSelection selection;
  late List<ShopModel> shops;

  // Prepare the test data before running the checks.
  setUp(() {
    shops = [
      shop('a', ['haircut', 'beard', 'hair_wash']),
      shop('b', ['haircut', 'colouring']),
      shop('c', ['shaving']),
    ];
    selection = CustomerBookingSelection();
    selection.replaceShops(shops);
  });

  test('closed shops and invalid menus are hidden', () {
    shops.add(shop('closed', ['haircut'], open: false));
    shops.add(shop('empty', []));
    shops.add(shop('invalid', ['unknown']));

    selection.replaceShops(shops);

    // Check the result against what this test expects.
    expect(selection.barbers.map((shop) => shop.placeId), ['a', 'b', 'c']);
    expect(selection.barbers.first.barberName, 'Barber a');
    expect(selection.canContinue, isFalse);
  });

  test('a shop opened from Maps shows only its own menu', () {
    final fromMap = CustomerBookingSelection(preferredBarberId: 'b');
    fromMap.replaceShops(shops);

    final menu = fromMap.availableServices.map((service) => service.id);

    expect(fromMap.selectedBarber?.placeId, 'b');
    expect(menu, ['colouring', 'haircut']);
    expect(fromMap.toggleService('beard'), isFalse);
  });

  test('GIVEN selected services WHEN a service is removed THEN price and time change', () {
    expect(selection.toggleService('haircut'), isTrue);
    expect(selection.toggleService('beard'), isTrue);
    expect(selection.toggleService('hair_wash'), isTrue);

    expect(selection.totalPrice.runtimeType, int);
    expect(selection.totalPrice, 950);
    expect(selection.totalMinutes, 60);
    expect(selection.canContinue, isTrue);

    expect(selection.toggleService('beard'), isTrue);
    expect(selection.totalPrice, 700);
    expect(selection.totalMinutes, 45);

    selection.clearServices();
    expect(selection.totalPrice, 0);
    expect(selection.totalMinutes, 0);
    expect(selection.canContinue, isFalse);
  });

  test('one barber must offer all selected services', () {
    selection.toggleService('haircut');
    final matches = selection.candidateBarbers.map((shop) => shop.placeId);
    expect(matches, ['a', 'b']);

    selection.toggleService('beard');

    expect(selection.candidateBarbers.single.placeId, 'a');
    expect(selection.canToggleService('colouring'), isFalse);
    expect(selection.toggleService('colouring'), isFalse);
    expect(selection.toggleService('unknown'), isFalse);
    expect(selection.selectBarber('b'), isFalse);
    expect(selection.barberId, isNull);
  });

  test('switching back to any barber keeps the haircut', () {
    selection.toggleService('haircut');
    expect(selection.selectBarber('b'), isTrue);
    expect(selection.candidateBarbers.single.placeId, 'b');
    expect(selection.serviceIds, ['haircut']);

    expect(selection.selectBarber(null), isTrue);
    expect(selection.serviceIds, ['haircut']);
    expect(selection.candidateBarbers.length, 2);
    expect(selection.totalPrice, 500);
  });

  test('refresh clears a removed service or shop', () {
    selection.selectBarber('a');
    selection.toggleService('beard');

    final warning = selection.replaceShops([shop('a', ['haircut'])]);

    expect(warning, isNotNull);
    expect(selection.serviceIds, isEmpty);
    expect(selection.canContinue, isFalse);
    expect(selection.replaceShops([]), isNotNull);
    expect(selection.barberId, isNull);
  });

  test('a duplicate shop appears only once', () {
    final first = shops.first;

    selection.replaceShops([first, first]);

    expect(selection.barbers.length, 1);
  });

  test('custom services work for repeat visits but not shared-only edits', () {
    const menu = ['haircut', 'custom_spa'];
    final salon = shop('a', menu);
    salon.ownServices = const [CatalogService('custom_spa', 'Hair spa', 45, 900)];

    final edit = CustomerBookingSelection(
      preferredBarberId: 'a',
      sharedOnly: true,
    );
    edit.replaceShops([salon]);
    expect(edit.prefillServices(menu), isNotNull);
    expect(edit.serviceIds, isEmpty);
    expect(edit.canContinue, isFalse);
    expect(edit.prefillServices(['haircut']), isNull);
    expect(edit.canContinue, isTrue);

    final repeat = CustomerBookingSelection(preferredBarberId: 'a');
    repeat.replaceShops([salon]);
    expect(repeat.prefillServices(menu), isNull);
    expect(repeat.totalMinutes, 75);
  });
}
