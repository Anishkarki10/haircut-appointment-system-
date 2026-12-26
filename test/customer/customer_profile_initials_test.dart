import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/utils/customer/profile/customer_profile_initials.dart';

void main() {
  test('Shows initials from both names', () {
    expect(customerProfileInitials(' Bikrant ', 'Basnet'), 'BB');
  });

  test('Handles missing names', () {
    expect(customerProfileInitials('', ''), '?');
    expect(customerProfileInitials('Bikrant', ''), 'B');
  });

  test('Keeps complete characters when forming initials', () {
    expect(customerProfileInitials('👩‍💻', 'Basnet'), '👩‍💻B');
    expect(customerProfileInitials('é', 'Basnet'), 'ÉB');
  });
}
