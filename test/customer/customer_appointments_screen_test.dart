import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/repo/customer/customer_appointments_repo.dart';
import 'package:haircut_appointment_booking_system/screens/customer/booking/customer_appointments_screen.dart';

void main() {
  late bool openedDiscover;
  late int unreadable;
  late int requests;

  setUp(() {
    openedDiscover = false;
    unreadable = 0;
    requests = 0;
  });

  Stream<CustomerAppointmentsResult> loadBookings() {
    requests++;
    final result = CustomerAppointmentsResult(
      const [],
      isCached: false,
      unreadable: unreadable,
    );
    return Stream.value(result);
  }

  Future<void> openHistory(WidgetTester tester) async {
    final history = CustomerAppointmentHistory(
      uid: 'customer',
      watchBookings: loadBookings,
      onDiscover: () => openedDiscover = true,
    );
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: history)));
    await tester.pumpAndSettle();
  }

  testWidgets('switch between upcoming and past visits', (tester) async {
    await openHistory(tester);
    expect(find.text('No upcoming appointments'), findsOneWidget);
    expect(find.byType(RefreshIndicator), findsOneWidget);
    expect(find.byTooltip('Refresh appointments'), findsNothing);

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
    await openHistory(tester);

    final button = find.text('Explore shops');
    await tester.ensureVisible(button);
    await tester.tap(button);

    expect(openedDiscover, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Retry reloads an incomplete appointment list', (tester) async {
    unreadable = 1;
    await openHistory(tester);
    expect(find.text('Appointment list incomplete'), findsOneWidget);
    expect(find.text('No upcoming appointments'), findsNothing);

    unreadable = 0;
    final retry = find.text('Retry');
    await tester.ensureVisible(retry);
    await tester.tap(retry);
    await tester.pumpAndSettle();

    expect(requests, 2);
    expect(find.text('No upcoming appointments'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
