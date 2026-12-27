// US96: a salon can show a public phone number on its listing.
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/model/shared/shop_model.dart';
import 'package:haircut_appointment_booking_system/model/shared/user_model.dart';
import 'package:haircut_appointment_booking_system/repo/shared/shop_repo_impl.dart';
import 'package:haircut_appointment_booking_system/utils/shared/app_validators.dart';

void main() {
  test('mobiles and landlines with an area code are accepted; empty means none', () {
    for (final ok in ['9812345678', '+977 9712345678', '01-4412345', '014412345', '061-123456', '']) {
      expect(AppValidators.shopPhone(ok), isNull, reason: ok);
    }
    for (final bad in ['12345', '9512345678', '98123456789', 'call me', '4412345']) {
      expect(AppValidators.shopPhone(bad), isNotNull, reason: bad);
    }
  });

  test('numbers are saved with +977 and without the leading 0', () {
    expect(AppValidators.shopPhoneToSave('98-1234-5678'), '+9779812345678');
    expect(AppValidators.shopPhoneToSave('01-4412345'), '+97714412345');
    expect(AppValidators.shopPhoneToSave('+977 9812345678'), '+9779812345678');
    expect(AppValidators.shopPhoneToSave('  '), '');
  });

  test('the listing reads the phone, and older listings have none', () {
    final shop = ShopModel.fromFirestore('b1', {'shopName': 'Salon', 'phone': '+9779812345678'});
    expect(shop.phone, '+9779812345678');
    expect(shop.phoneLabel, '+977 9812345678');
    expect(ShopModel.fromFirestore('b1', {'shopName': 'Salon'}).phone, '');
  });

  test('the phone stays when the salon edits its profile, and can be hidden', () async {
    final db = FakeFirebaseFirestore();
    final repo = ShopRepoImpl(firestore: db);
    final salon = UserModel(id: 'b1', firstName: 'Ram', lastName: 'Shrestha', contact: '+9779800000000',
        email: 'b1@test.com', role: 'barber', shopName: 'Salon', services: const ['haircut'],
        approvalStatus: UserModel.approvedStatus);
    await db.collection('users').doc('b1').set(salon.toMap());

    await expectLater(repo.updateShopPhone('b1', '+9779812345678'), throwsException); // not on the map yet
    await repo.saveMyShop(salon, address: 'Boudha', latitude: 27.72, longitude: 85.36);
    await repo.updateShopPhone('b1', '+9779812345678');
    // Moving the pin keeps it too (it only sets its own fields), but the fake
    // database drops other fields on a mergeFields set, so that isn't tested here.
    await repo.syncProfile(salon.copyWith(title: 'Barber'));
    expect((await repo.getMyShop('b1'))!.phone, '+9779812345678');

    await repo.updateShopPhone('b1', '');
    final doc = await db.collection('shops').doc('b1').get();
    expect(doc.data()!.containsKey('phone'), isFalse);
    // The owner's own account number is never copied to the listing.
    expect(doc.data()!.values, isNot(contains('+9779800000000')));
  });
}
