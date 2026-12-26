import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/widgets/customer/navigation_and_layout/customer_custom_bottom_navbar.dart';

void main() {
  testWidgets('all four tabs and a second Discover tap report their index', (tester) async {
    final taps = <int>[];
    final navbar = CustomBottomNav(currentIndex: 0, onTap: taps.add);

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(bottomNavigationBar: navbar)),
    );

    const labels = ['Discover', 'Maps', 'Bookings', 'Profile', 'Discover'];
    for (final label in labels) {
      final tab = find.text(label);
      expect(tab, findsOneWidget);
      await tester.tap(tab);
      await tester.pumpAndSettle();
    }

    expect(taps, [0, 1, 2, 3, 0]);
  });
}