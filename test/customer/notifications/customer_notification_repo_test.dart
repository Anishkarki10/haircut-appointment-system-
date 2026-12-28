// Tests the customer notification repo behaviour and expected results.
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/repo/customer/notifications/customer_notification_repo.dart';
import 'package:shared_preferences/shared_preferences.dart';
void main() {
  // Initialise the Flutter test binding before using widgets or plugins.
  TestWidgetsFlutterBinding.ensureInitialized();

  // Prepare the test data before running the checks.
  setUp(() {
    // Use mock device preferences so the test does not depend on saved app data.
    SharedPreferences.setMockInitialValues({});
  });

  test('notifications preferences are saved for each customer', () async {
    final repo = CustomerNotificationRepo();
    await repo.save('c1', {'settings': {'reminder': false}});
    final first = await repo.load('c1');
    final second = await repo.load('c2');

    // Check the result against what this test expects.
    expect(first['settings']['reminder'], isFalse);
    expect(second, isEmpty);
  });

  test('notifications history can be restored', () async {
    final repo = CustomerNotificationRepo();
    await repo.save('c1', {
      'notices': [{'id': 'visit', 'read': true}],
    });

    final restored = CustomerNotificationRepo();
    final result = await restored.load('c1');
    expect(result['notices'][0]['read'], isTrue);
  });
}