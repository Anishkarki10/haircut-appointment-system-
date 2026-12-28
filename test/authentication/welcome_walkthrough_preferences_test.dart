// Tests the welcome walkthrough preferences behaviour and expected results.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:haircut_appointment_booking_system/utils/shared/app_preferences.dart';

void main() {
  // Initialise the Flutter test binding before using widgets or plugins.
  TestWidgetsFlutterBinding.ensureInitialized();

  // Start each test with empty local preferences.
  setUp(() {
    // Use mock device preferences so the test does not depend on saved app data.
    SharedPreferences.setMockInitialValues({});
  });

  test('walkthrough is incomplete on first launch', () async {
    // Check the result against what this test expects.
    expect(
      await AppPreferences.hasCompletedWalkthrough(),
      isFalse,
    );
  });

  test('completing walkthrough saves the status', () async {
    await AppPreferences.completeWalkthrough();

    expect(
      await AppPreferences.hasCompletedWalkthrough(),
      isTrue,
    );

    final prefs = await AppPreferences.getPreferences();

    expect(
      prefs.getBool(AppPreferences.walkthroughKey),
      isTrue,
    );
  });

  test('completed walkthrough remains saved after reload', () async {
    await AppPreferences.completeWalkthrough();

    final prefs = await AppPreferences.getPreferences();
    await prefs.reload();

    expect(
      await AppPreferences.hasCompletedWalkthrough(),
      isTrue,
    );
  });

  test('logout does not reset walkthrough status', () async {
    await AppPreferences.saveLogin('customer1', 'customer');
    await AppPreferences.completeWalkthrough();

    await AppPreferences.clearLogin();

    expect(await AppPreferences.getUserId(), isNull);
    expect(await AppPreferences.getRole(), isNull);

    expect(
      await AppPreferences.hasCompletedWalkthrough(),
      isTrue,
    );
  });

  test('completing walkthrough more than once is safe', () async {
    await AppPreferences.completeWalkthrough();
    await AppPreferences.completeWalkthrough();

    expect(
      await AppPreferences.hasCompletedWalkthrough(),
      isTrue,
    );
  });
}