import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/widgets/customer/customer_custom_bottom_navbar.dart';

void main() {
  testWidgets('customer navigation reports every tab including a Discover retap',
          (tester) async {
        final taps = <int>[];
        await tester.pumpWidget(MaterialApp(home: Scaffold(
          bottomNavigationBar: CustomBottomNav(currentIndex: 0, onTap: taps.add),
        )));
        for (final label in ['Discover', 'Maps', 'Bookings', 'Profile', 'Discover']) {
          final tab = find.text(label);
          expect(tab, findsOneWidget);
          await tester.tap(tab);
          await tester.pumpAndSettle();
        }
        expect(taps, [0, 1, 2, 3, 0]);
      });
}