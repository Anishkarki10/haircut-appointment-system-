import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/widgets/barber_bottom_nav.dart';

void main() {
  Future<List<int>> pumpNav(WidgetTester tester, int current) async {
    final taps = <int>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(bottomNavigationBar: BarberBottomNav(currentIndex: current, onTap: taps.add)),
    ));
    return taps;
  }

  testWidgets('shows the four salon tabs and reports taps', (tester) async {
    final taps = await pumpNav(tester, 0);
    for (final label in ['Today', 'Services', 'Hours', 'Profile']) {
      expect(find.text(label), findsOneWidget);
    }
    await tester.tap(find.text('Hours'));
    await tester.tap(find.text('Profile'));
    expect(taps, [2, 3]);
  });

  testWidgets('marks only the current tab as selected', (tester) async {
    await pumpNav(tester, 1);
    expect(tester.getSemantics(find.bySemanticsLabel('Services')), isSemantics(isSelected: true));
    expect(tester.getSemantics(find.bySemanticsLabel('Today')), isSemantics(isSelected: false));
  });

  testWidgets('every tab is at least 48 pixels tall', (tester) async {
    await pumpNav(tester, 0);
    for (final label in ['Today', 'Services', 'Hours', 'Profile']) {
      expect(tester.getSize(find.bySemanticsLabel(label)).height, greaterThanOrEqualTo(48));
    }
  });
}
