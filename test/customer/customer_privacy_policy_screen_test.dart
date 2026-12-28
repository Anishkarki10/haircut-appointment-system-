// Tests the customer privacy policy screen behaviour and expected results.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/constants/customer/profile/customer_privacy_policy.dart';
import 'package:haircut_appointment_booking_system/screens/customer/profile/customer_privacy_policy_screen.dart';

void main() {
  testWidgets('displays all privacy policy sections without a connection',
      (tester) async {
    // Build the widget inside the test environment before interacting with it.
    await tester.pumpWidget(
      const MaterialApp(home: CustomerPrivacyPolicyScreen()),
    );
    // Wait for pending rebuilds and animations before checking the result.
    await tester.pumpAndSettle();

    // Check the result against what this test expects.
    expect(find.text(CustomerPrivacyPolicy.title), findsOneWidget);
    expect(find.text(CustomerPrivacyPolicy.introduction), findsOneWidget);

    // Scroll to each section and check its heading and content.
    for (final section in CustomerPrivacyPolicy.sections) {
      final heading = find.text(section['title']!);
      await tester.scrollUntilVisible(
        heading,
        200,
        scrollable: find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ),
      );
      expect(heading, findsOneWidget);
      expect(find.text(section['body']!), findsOneWidget);
    }

    expect(tester.takeException(), isNull);
  });

  testWidgets('back button returns to the previous screen', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const CustomerPrivacyPolicyScreen(),
                ),
              ),
              child: const Text('Open privacy policy'),
            ),
          ),
        ),
      ),
    );

    // Perform the same tap a user would make on the screen.
    await tester.tap(find.text('Open privacy policy'));
    await tester.pumpAndSettle();

    expect(find.text(CustomerPrivacyPolicy.title), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.text('Open privacy policy'), findsOneWidget);
    expect(find.byType(CustomerPrivacyPolicyScreen), findsNothing);
  });
}
