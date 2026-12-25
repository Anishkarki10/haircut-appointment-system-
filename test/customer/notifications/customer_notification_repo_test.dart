import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/repo/customer/notifications/customer_notifications_repo.dart';
import 'package:shared_preferences/shared_preferences.dart';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('notifications preferences are saved for each customer', () async {
    final repo = CustomerNotificationRepo();
    await repo.save('c1', {'settings': {'reminder': false}});
    final first = await repo.load('c1');
    final second = await repo.load('c2');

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