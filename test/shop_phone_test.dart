// US96: a salon can show a public phone number on its listing.
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/model/shared/shop_model.dart';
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
}
