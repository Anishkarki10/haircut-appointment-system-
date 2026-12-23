import 'package:haircut_appointment_booking_system/utils/shared/app_validators.dart';

void main() {
  void check(bool condition, String label) {
    if (!condition) throw StateError('Failed: $label');
  }
  check(AppValidators.name('Anita') == null, 'Latin name');
  check(AppValidators.name('अनिता') == null, 'Nepali name');
  check(AppValidators.name('Anne-Marie') == null, 'hyphenated name');
  check(AppValidators.name('123') != null, 'invalid name');
  check(AppValidators.email('test+1@example.com') == null, 'email alias');
  check(AppValidators.email('test..user@example.com') != null, 'double dot');
  check(AppValidators.email('test@example') != null, 'missing domain suffix');
  check(AppValidators.phone('9841234567') == null, 'mobile');
  check(AppValidators.phone('1234567890') != null, 'invalid mobile');
  check(AppValidators.phone('+9779841234567') == null, 'international mobile');
  check(AppValidators.internationalPhone('+9779841234567') == '+9779841234567', 'no double prefix');
  check(AppValidators.newPassword('1234567') != null, 'short new password');
  check(AppValidators.password('123456') == null, 'legacy password login');
  check(AppValidators.confirmPassword('different', 'Test1234') != null, 'mismatch');
  check(AppValidators.confirmPassword('Test1234', 'Test1234') == null, 'matching');
  check(AppValidators.shopName('  ') == 'Enter your salon name', 'empty salon name');
  check(AppValidators.shopName('Kapal Salon') == null, 'salon name');
  check(AppValidators.shopAddress('') == 'Enter your salon address', 'empty salon address');
  check(AppValidators.shopAddress('Itahari-4, Sunsari') == null, 'salon address');
  check(AppValidators.barberName('  ') == "Enter the barber's name", 'empty barber name');
  check(AppValidators.barberName('Ram') == null, 'barber name');
  check(AppValidators.barberName('राम') == null, 'Nepali barber name');
  check(AppValidators.barberName('x' * 41) == 'Use at most 40 characters', 'long barber name');
  check(AppValidators.barberName('Ram|Sita') != null, 'barber name with |');
  check(AppValidators.barberName('ram  karki', taken: ['Ram Karki']) != null, 'duplicate barber name');
  print('All validation checks passed.');
}
