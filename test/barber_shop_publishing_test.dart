import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/constants/shared/service_catalog.dart';
import 'package:haircut_appointment_booking_system/model/shared/user_model.dart';
import 'package:haircut_appointment_booking_system/repo/shared/shop_repo.dart';
import 'package:haircut_appointment_booking_system/viewmodel/shared/shop_view_model.dart';
import 'package:haircut_appointment_booking_system/model/shared/shop_model.dart';

// In-memory ShopRepo that can be told to fail, to test the view model.
class FakeShopRepo implements ShopRepo {
  final docs = <String, Map<String, dynamic>>{};
  bool failSync = false;

  Map<String, dynamic> _profile(UserModel b) => {
    'barberId': b.id, 'barberName': b.name, 'shopName': b.shopName, 'title': b.title,
    'specialties': b.specialties, 'acceptingClients': b.acceptingClients,
    'services': b.services, 'startingPrice': startingPriceFor(b.services),
  };

  @override
  Future<List<ShopModel>> getShops() async => [
    for (final e in docs.entries)
      if (e.value['acceptingClients'] == true) ShopModel.fromFirestore(e.key, e.value),
  ];

  @override
  Future<ShopModel?> getMyShop(String id) async =>
      docs[id] == null ? null : ShopModel.fromFirestore(id, docs[id]!);

  @override
  Future<void> saveMyShop(UserModel b, {required String address, required double latitude, required double longitude}) async {
    if (!isValidShopPoint(latitude, longitude)) throw Exception('invalid-shop-location');
    docs[b.id] = {..._profile(b), 'address': address, 'latitude': latitude, 'longitude': longitude};
  }

  @override
  Future<void> updateShopName(String barberId, String newName) async {
    final shopName = newName.trim();
    if (shopName.isEmpty) throw Exception('invalid-shop-name');

    final shop = docs[barberId];
    if (shop != null) {
      shop['shopName'] = shopName;
    }
  }

  @override
  Future<void> syncProfile(UserModel b) async {
    if (failSync) throw Exception('unavailable');
    if (docs[b.id] != null) docs[b.id]!.addAll(_profile(b));
  }

  @override
  Future<void> updateShopPhone(String barberId, String phone) async {
    final shop = docs[barberId];
    if (shop == null) throw Exception('shop-not-published');
    phone.isEmpty ? shop.remove('phone') : shop['phone'] = phone;
  }

  @override
  Future<void> deleteMyShop(String id) async => docs.remove(id);
}

UserModel barber({List<String> services = const ['haircut', 'beard'], bool accepting = true}) => UserModel(
  id: 'b1', firstName: 'Test', lastName: 'Barber', contact: '', email: 'b1@test.com',
  role: 'barber', shopName: 'KapalTime Test Shop', services: services, acceptingClients: accepting,
  approvalStatus: UserModel.approvedStatus,
);

void main() {
  group('isValidShopPoint', () {
    test('accepts a real Kathmandu point', () => expect(isValidShopPoint(27.721534, 85.362017), isTrue));
    test('rejects the 0,0 placeholder', () => expect(isValidShopPoint(0, 0), isFalse));
    test('rejects NaN and infinity', () {
      expect(isValidShopPoint(double.nan, 85.3), isFalse);
      expect(isValidShopPoint(27.7, double.infinity), isFalse);
    });
    test('rejects latitudes the map cannot show', () => expect(isValidShopPoint(89, 85.3), isFalse));
  });

  group('ShopViewModel publishing', () {
    late FakeShopRepo repo;
    late ShopViewModel vm;
    setUp(() {
      repo = FakeShopRepo();
      vm = ShopViewModel(shopRepo: repo);
    });

    test('saves exact coordinates under the barber id', () async {
      expect(await vm.saveMyShop(barber(), address: 'Boudha, Kathmandu', latitude: 27.7215341, longitude: 85.3620179), isTrue);
      expect(repo.docs.keys, ['b1']);
      expect(repo.docs['b1']!['latitude'], 27.7215341);
      expect(repo.docs['b1']!['startingPrice'], 250); // beard is the cheaper of the two
      expect(vm.myShop?.placeId, 'b1');
    });

    test('refuses to publish 0,0', () async {
      expect(await vm.saveMyShop(barber(), address: 'Somewhere', latitude: 0, longitude: 0), isFalse);
      expect(repo.docs, isEmpty);
    });

    test('service changes sync without moving the pin', () async {
      await vm.saveMyShop(barber(), address: 'Boudha', latitude: 27.72, longitude: 85.36);
      expect(await vm.syncProfile(barber(services: ['colouring'])), isTrue);
      expect(repo.docs['b1']!['services'], ['colouring']);
      expect(repo.docs['b1']!['startingPrice'], 1500);
      expect(repo.docs['b1']!['latitude'], 27.72);
    });

    test('not accepting clients hides the shop from customers', () async {
      await vm.saveMyShop(barber(), address: 'Boudha', latitude: 27.72, longitude: 85.36);
      await vm.syncProfile(barber(accepting: false));
      await vm.loadShops();
      expect(vm.shops, isEmpty);
      await vm.syncProfile(barber(accepting: true));
      await vm.loadShops();
      expect(vm.shops.single.placeId, 'b1');
    });

    test('a failed sync is reported and can be retried', () async {
      await vm.saveMyShop(barber(), address: 'Boudha', latitude: 27.72, longitude: 85.36);
      repo.failSync = true;
      expect(await vm.syncProfile(barber(services: ['shaving'])), isFalse);
      expect(vm.needsSync, isTrue);
      repo.failSync = false;
      expect(await vm.retrySync(), isTrue);
      expect(vm.needsSync, isFalse);
      expect(repo.docs['b1']!['startingPrice'], 300);
    });

    test('US96: the salon phone can be shown and hidden again', () async {
      await vm.saveMyShop(barber(), address: 'Boudha', latitude: 27.72, longitude: 85.36);
      expect(await vm.updateShopPhone('b1', '+9779812345678'), isTrue);
      expect(repo.docs['b1']!['phone'], '+9779812345678');
      expect(vm.myShop!.phone, '+9779812345678');
      expect(await vm.updateShopPhone('b1', ''), isTrue);
      expect(repo.docs['b1']!.containsKey('phone'), isFalse);
      expect(vm.myShop!.phone, '');
    });

    test('US96: a salon not on the map yet cannot add a phone', () async {
      expect(await vm.updateShopPhone('b1', '+9779812345678'), isFalse);
      expect(vm.error, contains('shop-not-published'));
    });

    test('removing the shop deletes the listing', () async {
      await vm.saveMyShop(barber(), address: 'Boudha', latitude: 27.72, longitude: 85.36);
      expect(await vm.deleteMyShop('b1'), isTrue);
      expect(repo.docs, isEmpty);
      expect(vm.myShop, isNull);
    });
  });

  // firestore.rules repeats the catalog ids and prices so the server can
  // check booking prices. This fails if the two ever drift apart.
  test('firestore.rules matches the service catalog', () {
    final rules = File('firestore.rules').readAsStringSync();
    final ids = RegExp(r"function catalogIds\(\) \{\s*return \[([^\]]*)\]")
        .firstMatch(rules)!
        .group(1)!
        .split(',')
        .map((s) => s.trim().replaceAll("'", ''))
        .toSet();
    expect(ids, {for (final s in serviceCatalog) s.id});

    // bookingPrice() falls back to the catalog price: prices.get('haircut', 500).
    final prices = <String, int>{};
    for (final m in RegExp(r"prices\.get\('(\w+)', (\d+)\)").allMatches(rules)) {
      prices[m.group(1)!] = int.parse(m.group(2)!);
    }
    expect(prices, {for (final s in serviceCatalog) s.id: s.price});
  });
}
