// Tests the shop repo behaviour and expected results.
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/repo/shared/shop_repo_impl.dart';

void main() {
  late FakeFirebaseFirestore fakeFirestore;
  late ShopRepoImpl repo;

  // Prepare the test data before running the checks.
  setUp(() {
    fakeFirestore = FakeFirebaseFirestore();
    repo = ShopRepoImpl(firestore: fakeFirestore);
  });

  test('getShops returns an empty list when no shops exist', () async {
    final shops = await repo.getShops();

    // Check the result against what this test expects.
    expect(shops, isEmpty);
  });

  test('getShops returns all shops accepting customers', () async {
    final shops = fakeFirestore.collection('shops');
    await shops.doc('b1').set({'shopName': 'Style', 'acceptingClients': true});
    await shops.doc('b2').set({'shopName': 'Trim', 'acceptingClients': true});

    final result = await repo.getShops();

    expect(result.length, 2);
    expect(result.map((shop) => shop.name), containsAll(['Style', 'Trim']));
  });

  test('getShops excludes shops that stopped accepting customers', () async {
    await fakeFirestore.collection('shops').doc('b1').set({
      'shopName': 'Closed Salon',
      'acceptingClients': false,
    });

    final result = await repo.getShops();

    expect(result, isEmpty);
  });

  test('getShops returns the shop ID, name and address', () async {
    await fakeFirestore.collection('shops').doc('b1').set({
      'shopName': 'Style Salon',
      'address': 'Sukedhara',
      'acceptingClients': true,
    });

    final result = await repo.getShops();

    expect(result.single.placeId, 'b1');
    expect(result.single.name, 'Style Salon');
    expect(result.single.address, 'Sukedhara');
  });

  test('getShops returns the published haircut price', () async {
    await fakeFirestore.collection('shops').doc('b1').set({
      'shopName': 'Style Salon',
      'acceptingClients': true,
      'services': ['haircut'],
      'prices': {'haircut': 650},
    });

    final result = await repo.getShops();
    final shop = result.single;

    expect(shop.priceOf(shop.offeredServices.single), 650);
  });
}