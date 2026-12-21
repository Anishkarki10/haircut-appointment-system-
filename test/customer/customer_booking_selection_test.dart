import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/constants/customer/customer_service_catalog.dart';
import 'package:haircut_appointment_booking_system/model/customer/customer_booking_selection.dart';
import 'package:haircut_appointment_booking_system/model/customer/customer_shop_model.dart';

// Only these in-memory fixtures are used in tests, never in the real app.
ShopModel shop(String id, List<String> services, {bool accepting = true}) {
  return ShopModel.fromFirestore(id, {
    'shopName': 'Shop $id',
    'barberName': 'Barber $id',
    'address': 'Boudha, Kathmandu',
    'latitude': 27.72,
    'longitude': 85.36,
    'services': services,
    'acceptingClients': accepting,
  });
}

void main() {
  test('prefill respects shared-only editing without blocking repeat visits', () {
    final salon = shop('a', ['haircut', 'custom_spa']);
    salon.ownServices = const [CatalogService('custom_spa', 'Hair spa', 45, 900)];
    final edit = CustomerBookingSelection(preferredBarberId: 'a', sharedOnly: true)
      ..replaceShops([salon]);
    expect(edit.prefillServices(['haircut', 'custom_spa']), isNotNull);
    expect(edit.serviceIds, isEmpty);
    expect(edit.canContinue, isFalse);
    expect(edit.prefillServices(['haircut']), isNull);
    expect(edit.canContinue, isTrue);
    final repeat = CustomerBookingSelection(preferredBarberId: 'a')
      ..replaceShops([salon]);
    expect(repeat.prefillServices(['haircut', 'custom_spa']), isNull);
    expect(repeat.totalMinutes, 75);
  });

  late CustomerBookingSelection selection;
  late List<ShopModel> shops;

  setUp(() {
    shops = [
      shop('a', ['haircut', 'beard', 'hair_wash']),
      shop('b', ['haircut', 'colouring']),
      shop('c', ['shaving']),
      shop('closed', ['haircut'], accepting: false),
      shop('empty', []),
      shop('invalid', ['unknown']),
    ];
    selection = CustomerBookingSelection();
    selection.replaceShops(shops);
  });

  test('shows published accepting barbers with known services only', () {
    expect(selection.barbers.map((s) => s.placeId), ['a', 'b', 'c']);
    expect(selection.barbers.first.barberName, 'Barber a');
    expect(selection.canContinue, isFalse);
  });

  test('preselects the shop chosen from the map or details', () {
    final fromMap = CustomerBookingSelection(preferredBarberId: 'b');
    fromMap.replaceShops(shops);
    expect(fromMap.selectedBarber?.placeId, 'b');
    expect(fromMap.availableServices.map((s) => s.id), ['colouring', 'haircut']);
    expect(fromMap.toggleService('beard'), isFalse);
  });

  test('adds and removes services and calculates exact catalog totals', () {
    expect(selection.toggleService('haircut'), isTrue);
    expect(selection.toggleService('beard'), isTrue);
    expect(selection.toggleService('hair_wash'), isTrue);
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

  test('any barber must offer every service in the selection', () {
    selection.toggleService('haircut');
    expect(selection.candidateBarbers.map((s) => s.placeId), ['a', 'b']);
    selection.toggleService('beard');
    expect(selection.candidateBarbers.map((s) => s.placeId), ['a']);
    expect(selection.canToggleService('colouring'), isFalse);
    expect(selection.toggleService('colouring'), isFalse);
    expect(selection.toggleService('unknown'), isFalse);
    expect(selection.selectBarber('b'), isFalse);
    expect(selection.barberId, isNull);
  });

  test('switching compatible barbers preserves selected services', () {
    selection.toggleService('haircut');
    expect(selection.selectBarber('b'), isTrue);
    expect(selection.candidateBarbers.single.placeId, 'b');
    expect(selection.serviceIds, ['haircut']);
    expect(selection.selectBarber(null), isTrue);
    expect(selection.candidateBarbers.length, 2);
    expect(selection.totalPrice, 500);
  });

  test('refresh clears invalid selections and reports what changed', () {
    selection.selectBarber('a');
    selection.toggleService('beard');
    final notice = selection.replaceShops([shop('a', ['haircut'])]);
    expect(notice, isNotNull);
    expect(selection.serviceIds, isEmpty);
    expect(selection.canContinue, isFalse);
    expect(selection.replaceShops([]), isNotNull);
    expect(selection.barberId, isNull);
  });

  test('duplicate listings do not duplicate matching barbers', () {
    selection.replaceShops([shops.first, shops.first]);
    expect(selection.barbers.length, 1);
  });
}