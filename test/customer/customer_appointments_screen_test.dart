import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/repo/customer/customer_appointments_repo.dart';
import 'package:haircut_appointment_booking_system/screens/customer/customer_appointments_screen.dart';

void main() {
  Future<void> openHistory(WidgetTester tester, {
    VoidCallback? onDiscover,
    Stream<CustomerAppointmentsResult> Function()? watch,
  }) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(
      body: CustomerAppointmentHistory(
        uid: 'customer-a',
        onDiscover: onDiscover ?? () {},
        watchBookings: watch ?? () => Stream.value(
          const CustomerAppointmentsResult([], isCached: false),
        ),
      ),
    )));
    await tester.pumpAndSettle();
  }

  testWidgets('switches between upcoming and past visits', (tester) async {
    await openHistory(tester);
    expect(find.text('No upcoming appointments'), findsOneWidget);
    await tester.tap(find.text('Past'));
    await tester.pumpAndSettle();
    expect(find.text('No past appointments'), findsOneWidget);
    expect(find.text('Explore shops'), findsNothing);
    await tester.tap(find.text('View upcoming appointments'));
    await tester.pumpAndSettle();
    expect(find.text('No upcoming appointments'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Explore shops opens Discover', (tester) async {
    var opened = false;
    await openHistory(tester, onDiscover: () => opened = true);
    final explore = find.text('Explore shops');
    await tester.ensureVisible(explore);
    await tester.tap(explore);
    expect(opened, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('an incomplete list can recover on retry', (tester) async {
    var calls = 0;
    await openHistory(tester, watch: () {
      calls++;
      return Stream.value(CustomerAppointmentsResult(
        const [], isCached: false, unreadable: calls == 1 ? 1 : 0,
      ));
    });
    expect(find.text('Appointment list incomplete'), findsOneWidget);
    expect(find.text('No upcoming appointments'), findsNothing);
    await tester.ensureVisible(find.text('Retry'));
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.text('No upcoming appointments'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}