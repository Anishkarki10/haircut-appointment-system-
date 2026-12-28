// Tests the app validators behaviour and expected results.
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/utils/shared/app_validators.dart';

void main() {
  group('Customer form validation', () {
    test('GIVEN a valid email WHEN checked THEN there is no error', () {
      final result = AppValidators.email('customer@example.com');

      // Check the result against what this test expects.
      expect(result, isNull);
    });

    test('GIVEN an incomplete email WHEN checked THEN show an error', () {
      final result = AppValidators.email('customer@');

      expect(result, 'Enter a valid email address');
    });

    test('GIVEN a blank name WHEN checked THEN ask for a name', () {
      final result = AppValidators.name('   ');

      expect(result, 'Enter your name');
    });

    test('GIVEN a Nepal number WHEN checked THEN accept the country code', () {
      final result = AppValidators.phone('+977 9800000000');

      expect(result, isNull);
    });

    test('GIVEN a short phone number WHEN checked THEN show an error', () {
      final result = AppValidators.phone('98000');

      expect(result, isNotNull);
    });

    test('GIVEN a short new password WHEN checked THEN show an error', () {
      final result = AppValidators.newPassword('abc123');

      expect(result, 'Use at least 8 characters');
    });

    test('GIVEN matching passwords WHEN confirmed THEN there is no error', () {
      final result = AppValidators.confirmPassword('Example123', 'Example123');

      expect(result, isNull);
    });

    test('GIVEN different passwords WHEN confirmed THEN show an error', () {
      final result = AppValidators.confirmPassword('Example123', 'Example456');

      expect(result, 'Passwords do not match');
    });
  });
}