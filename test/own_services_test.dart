import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/constants/customer/customer_service_catalog.dart';
import 'package:haircut_appointment_booking_system/model/customer/customer_user_model.dart';
import 'package:haircut_appointment_booking_system/model/customer/customer_shop_model.dart';

const keratin = CatalogService('custom_a1', 'Keratin treatment', 90, 3500);
const fade = CatalogService('custom_b2', 'Skin fade', 40, 450);

UserModel salon({List<String> services = const ['haircut', 'custom_a1'],
    List<CatalogService> own = const [keratin, fade]}) => UserModel(
  id: 's1', firstName: 'Ram', lastName: 'Shrestha', contact: '', email: 's1@test.com',
  role: 'barber', shopName: 'Kapal Salon', services: services, ownServices: own,
);

// Compare by details; CatalogService has no == of its own.
List<String> describe(List<CatalogService> services) =>
    [for (final s in services) '${s.id} ${s.name} ${s.minutes} ${s.price}'];

void main() {
  test('own services are saved as three maps with the same ids', () {
    expect(salon().toMap()['ownServices'], {
      'names': {'custom_a1': 'Keratin treatment', 'custom_b2': 'Skin fade'},
      'minutes': {'custom_a1': 90, 'custom_b2': 40},
      'prices': {'custom_a1': 3500, 'custom_b2': 450},
    });
  });

  test('own services survive saving, loading and editing the profile', () {
    final loaded = UserModel.fromMap(salon().toMap());
    expect(describe(loaded.ownServices), describe([keratin, fade]));
    expect(describe(loaded.copyWith(title: 'Owner').ownServices), describe([keratin, fade]));
    expect(loaded.copyWith(ownServices: []).ownServices, isEmpty);
  });

  test('older profiles and shops have no own services', () {
    final old = salon().toMap()..remove('ownServices');
    expect(UserModel.fromMap(old).ownServices, isEmpty);
    expect(ShopModel.fromFirestore('s1', {'shopName': 'Shop'}).ownServices, isEmpty);
  });

  test('damaged entries are skipped, the rest still load', () {
    final own = readOwnServices({
      'names': {'custom_a1': 'Keratin treatment', 'custom_c': 'No price', 'custom_d': 5, 'haircut': 'Fake'},
      'minutes': {'custom_a1': 90, 'custom_c': 30, 'custom_d': 30, 'haircut': 30},
      'prices': {'custom_a1': 3500, 'custom_d': 300, 'haircut': 1},
    });
    expect(describe(own), describe([keratin]));
    expect(readOwnServices('bad'), isEmpty);
    expect(readOwnServices({'names': []}), isEmpty);
  });

  test('the starting price counts own services only when offered', () {
    expect(startingPriceFor(['haircut', 'custom_a1'], {}, [keratin, fade]), 500);
    expect(startingPriceFor(['haircut', 'custom_b2'], {}, [keratin, fade]), 450);
    expect(startingPriceFor(['custom_a1'], {}, [keratin, fade]), 3500);
  });

  test('a salon with only own services shows a "From" price', () {
    final shop = ShopModel.fromFirestore('s1', {
      'shopName': 'Shop', 'services': ['custom_b2'], 'ownServices': ownServicesToMap([fade]),
    });
    expect(shop.priceLabel, 'From Rs. 450');
  });

  test('new ids match the rules and are in the order they were made', () async {
    final first = newOwnServiceId();
    await Future<void>.delayed(const Duration(milliseconds: 2));
    final second = newOwnServiceId();
    expect(first, matches(RegExp(r'^custom_[a-z0-9]{1,20}$')));
    expect(first.compareTo(second), lessThan(0));
  });

  test('the limits match firestore.rules', () {
    final rules = File('firestore.rules')
        .readAsStringSync()
        .replaceAll('\r\n', '\n');
    expect(rules, contains('own.names.size() <= $maxOwnServices\n'));
    expect(rules, contains('[^|]{1,$maxOwnServiceName}'));
    expect(rules, contains('ownIds.size() <= $maxOwnServicesPerBooking '));
    expect(rules, contains('services.size() <= ${serviceCatalog.length + maxOwnServices}\n'));
  });
}
