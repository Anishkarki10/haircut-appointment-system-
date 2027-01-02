import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:haircut_appointment_booking_system/model/admin_stats.dart';
import 'package:haircut_appointment_booking_system/screens/admin_conflicts_screen.dart';
import 'package:haircut_appointment_booking_system/screens/admin_home_screen.dart';
import 'package:haircut_appointment_booking_system/viewmodel/admin_bookings_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/admin_conflicts_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/admin_dashboard_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/admin_recent_bookings_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/admin_reports_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/registration_review_view_model.dart';

import 'admin_dashboard_test.dart' show FakeAdminRepo, FakePendingRepo;
import 'booking_conflicts_test.dart' show booking, schedule;

void main() {
  group('AdminConflictsScreen', () {
    Future<FakeAdminRepo> pumpScreen(WidgetTester tester, FakeAdminRepo repo) async {
      await tester.pumpWidget(ChangeNotifierProvider(
        create: (_) => AdminConflictsViewModel(adminRepo: repo),
        child: const MaterialApp(home: AdminConflictsScreen()),
      ));
      await tester.pumpAndSettle();
      return repo;
    }

    testWidgets('shows the no booking conflicts message (US #86)', (tester) async {
      await pumpScreen(tester, FakeAdminRepo()..schedules = {'b1': schedule()});
      expect(find.text('No booking conflicts'), findsOneWidget);
      expect(find.textContaining('Last checked at'), findsOneWidget);
    });

    testWidgets('lists an overlap with both bookings (US #44)', (tester) async {
      await pumpScreen(tester, FakeAdminRepo()
        ..active = [booking('a', 600), booking('b', 600)]
        ..schedules = {'b1': schedule()});
      expect(find.text('Overlapping bookings'), findsOneWidget);
      expect(find.text('MON 4 JAN'), findsOneWidget);
      expect(find.textContaining('Customer a'), findsOneWidget);
      expect(find.textContaining('Customer b'), findsOneWidget);
      expect(find.widgetWithText(TextButton, 'Cancel'), findsNWidgets(2));
    });

    testWidgets('cancelling needs a reason, then resolves the conflict (US #85)', (tester) async {
      final repo = await pumpScreen(tester, FakeAdminRepo()
        ..active = [booking('a', 600), booking('b', 600)]
        ..schedules = {'b1': schedule()});

      await tester.tap(find.widgetWithText(TextButton, 'Cancel').first);
      await tester.pumpAndSettle();
      expect(find.text('Cancel Customer a\'s booking?'), findsOneWidget);

      await tester.tap(find.text('Cancel booking'));
      await tester.pumpAndSettle();
      expect(find.text('Tell the customer why it was cancelled'), findsOneWidget);
      expect(repo.cancelled, isEmpty);

      await tester.tap(find.text('Another booking already has this time.'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel booking'));
      await tester.pumpAndSettle();

      expect(repo.cancelled['a'], 'Another booking already has this time.');
      expect(find.text('No booking conflicts'), findsOneWidget);
    });

    testWidgets('keeping the booking changes nothing', (tester) async {
      final repo = await pumpScreen(tester, FakeAdminRepo()
        ..active = [booking('a', 510)]
        ..schedules = {'b1': schedule()});
      expect(find.text('Booked outside opening hours'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keep booking'));
      await tester.pumpAndSettle();
      expect(repo.cancelled, isEmpty);
      expect(find.text('Booked outside opening hours'), findsOneWidget);
    });
  });

  group('admin overview', () {
    Future<void> pumpHome(WidgetTester tester, FakeAdminRepo admin) async {
      await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AdminDashboardViewModel(adminRepo: admin)),
          ChangeNotifierProvider(create: (_) => AdminBookingsViewModel(adminRepo: admin)),
          ChangeNotifierProvider(create: (_) => AdminRecentBookingsViewModel(adminRepo: admin)),
          ChangeNotifierProvider(create: (_) => AdminReportsViewModel(adminRepo: admin)),
          ChangeNotifierProvider(create: (_) => AdminConflictsViewModel(adminRepo: admin)),
          ChangeNotifierProvider(create: (_) => RegistrationReviewViewModel(userRepo: FakePendingRepo())),
        ],
        child: const MaterialApp(home: AdminHomeScreen()),
      ));
      await tester.pumpAndSettle();
    }

    testWidgets('conflicts tile opens the conflicts list', (tester) async {
      await pumpHome(tester, FakeAdminRepo()
        ..active = [booking('a', 600), booking('b', 600)]
        ..schedules = {'b1': schedule()});
      await tester.scrollUntilVisible(find.text('1 booking conflict to resolve'), 200);
      await tester.tap(find.text('1 booking conflict to resolve'));
      await tester.pumpAndSettle();
      expect(find.text('Booking conflicts'), findsOneWidget);
      expect(find.text('Overlapping bookings'), findsOneWidget);
    });

    testWidgets('says when there are no booking conflicts', (tester) async {
      await pumpHome(tester, FakeAdminRepo()..attention = AdminAttention.none);
      await tester.scrollUntilVisible(find.text('No booking conflicts in the next 30 days'), 200);
      expect(find.text('No booking conflicts in the next 30 days'), findsOneWidget);
    });

    testWidgets('week summary under the chart (US #81)', (tester) async {
      await pumpHome(tester, FakeAdminRepo());
      // The fake counts 0..6 for the seven days, today busiest.
      await tester.scrollUntilVisible(find.textContaining('21 bookings in the last 7 days'), 200);
      expect(find.textContaining('busiest on'), findsOneWidget);
    });

    testWidgets('bookings tab moves between days', (tester) async {
      await pumpHome(tester, FakeAdminRepo());
      await tester.tap(find.text('Bookings').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('By day'));
      await tester.pumpAndSettle();
      expect(find.text('Today'), findsOneWidget);
      await tester.tap(find.byTooltip('Previous day'));
      await tester.pumpAndSettle();
      expect(find.text('Today'), findsNothing);
      await tester.tap(find.byTooltip('Next day'));
      await tester.pumpAndSettle();
      expect(find.text('Today'), findsOneWidget);
    });
  });
}
