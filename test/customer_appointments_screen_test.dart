import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/screens/customer_appointments_screen.dart';

void main() {
  testWidgets('shows the upcoming section and switches to past', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: CustomerAppointmentsScreen(onDiscover: () {}),
      ),
    ));

    expect(find.text('Appointments'), findsOneWidget);
    expect(find.text('Upcoming appointments'), findsOneWidget);
    expect(find.text('Explore shops'), findsOneWidget);

    await tester.tap(find.text('Past'));
    await tester.pumpAndSettle();
    expect(find.text('Past appointments'), findsOneWidget);
    expect(find.text('Explore shops'), findsNothing);

    await tester.tap(find.text('Upcoming'));
    await tester.pumpAndSettle();
    expect(find.text('Upcoming appointments'), findsOneWidget);
  });

  testWidgets('explore shops calls the Discover navigation callback', (tester) async {
    bool openedDiscover = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: CustomerAppointmentsScreen(
          onDiscover: () => openedDiscover = true,
        ),
      ),
    ));

    await tester.tap(find.text('Explore shops'));
    expect(openedDiscover, isTrue);
  });
}
