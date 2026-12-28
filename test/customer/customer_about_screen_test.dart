// Tests the customer about screen behaviour and expected results.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:haircut_appointment_booking_system/screens/customer/profile/customer_about_screen.dart';
import 'package:haircut_appointment_booking_system/screens/customer/profile/customer_privacy_policy_screen.dart';

void main() {
  final fakeInfo = PackageInfo(
    appName: 'KapalTime',
    packageName: 'com.example.kapaltime',
    version: '2.4.1',
    buildNumber: '15',
    buildSignature: '',
  );

  testWidgets('Displays app version and build number', (tester) async {
    // Build the widget inside the test environment before interacting with it.
    await tester.pumpWidget(
      MaterialApp(
        home: CustomerAboutScreen(
          packageInfoLoader: () async => fakeInfo,
        ),
      ),
    );

    // Wait for pending rebuilds and animations before checking the result.
    await tester.pumpAndSettle();

    // Check the result against what this test expects.
    expect(find.text('About KapalTime'), findsOneWidget);
    expect(find.text('2.4.1'), findsOneWidget);
    expect(find.text('15'), findsOneWidget);
  });

  testWidgets('Retries loading app version', (tester) async {
    int requests = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: CustomerAboutScreen(
          packageInfoLoader: () async {
            requests++;
            if (requests == 1) {
              throw StateError('Version unavailable');
            }
            return fakeInfo;
          },
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('App version unavailable'), findsOneWidget);

    // Perform the same tap a user would make on the screen.
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(requests, 2);
    expect(find.text('2.4.1'), findsOneWidget);
  });

  testWidgets('Opens Privacy Policy', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CustomerAboutScreen(
          packageInfoLoader: () async => fakeInfo,
        ),
      ),
    );

    await tester.pumpAndSettle();

    final privacy = find.text('Privacy Policy');

    await tester.scrollUntilVisible(
      privacy,
      150,
      scrollable: find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ),
    );

    await tester.tap(privacy);
    await tester.pumpAndSettle();

    expect(
      find.byType(CustomerPrivacyPolicyScreen),
      findsOneWidget,
    );
  });
}
