// Tests the customer widget behaviour and expected results.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/widgets/customer/navigation_and_layout/customer_custom_bottom_navbar.dart';

void main() {
  testWidgets('all four tabs and a second Discover tap report their index', (tester) async {
    final taps = <int>[];
    final navbar = CustomBottomNav(currentIndex: 0, onTap: taps.add);

    // Build the widget inside the test environment before interacting with it.
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(bottomNavigationBar: navbar)),
    );

    const labels = ['Discover', 'Maps', 'Bookings', 'Profile', 'Discover'];
    for (final label in labels) {
      final tab = find.text(label);
      // Check the result against what this test expects.
      expect(tab, findsOneWidget);
      // Perform the same tap a user would make on the screen.
      await tester.tap(tab);
      // Wait for pending rebuilds and animations before checking the result.
      await tester.pumpAndSettle();
    }

    expect(taps, [0, 1, 2, 3, 0]);
  });
}