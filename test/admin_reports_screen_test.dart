import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:haircut_appointment_booking_system/model/admin_stats.dart';
import 'package:haircut_appointment_booking_system/screens/admin_home_screen.dart';
import 'package:haircut_appointment_booking_system/screens/admin_reports_screen.dart';
import 'package:haircut_appointment_booking_system/viewmodel/admin_bookings_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/admin_conflicts_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/admin_dashboard_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/admin_recent_bookings_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/admin_reports_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/registration_review_view_model.dart';

import 'admin_dashboard_test.dart' show FakeAdminRepo, FakePendingRepo;
import 'admin_reports_view_model_test.dart' show problemReport, sita;

Future<void> pump(WidgetTester tester, FakeAdminRepo repo, Widget home) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => AdminDashboardViewModel(adminRepo: repo)),
      ChangeNotifierProvider(create: (_) => AdminBookingsViewModel(adminRepo: repo)),
      ChangeNotifierProvider(create: (_) => AdminRecentBookingsViewModel(adminRepo: repo)),
      ChangeNotifierProvider(create: (_) => AdminReportsViewModel(adminRepo: repo)),
      ChangeNotifierProvider(create: (_) => AdminConflictsViewModel(adminRepo: repo)),
      ChangeNotifierProvider(create: (_) => RegistrationReviewViewModel(userRepo: FakePendingRepo())),
    ],
    child: MaterialApp(home: home),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('US106: open a report, mark it as sorted, and it leaves the open list', (tester) async {
    final repo = FakeAdminRepo()
      ..customers = {'c1': sita}
      ..reports = [problemReport('a')];
    await pump(tester, repo, const AdminReportsScreen());
    expect(find.text('Open (1)'), findsOneWidget);
    await tester.tap(find.text('Sita Rai'));
    await tester.pumpAndSettle();
    expect(find.text('sita@example.test'), findsOneWidget);
    expect(find.text('Call'), findsOneWidget);
    expect(find.text('30 Dec 2026, 9:45 AM'), findsOneWidget);
    await tester.tap(find.text('Mark as sorted'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(repo.sorted, {'a': true});
    expect(find.text('Open again'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('All sorted'), findsOneWidget);
    expect(find.text('Sorted (1)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('US106: a deleted account has no contact buttons', (tester) async {
    await pump(tester, FakeAdminRepo()..reports = [problemReport('a')], const AdminReportsScreen());
    await tester.tap(find.text('Deleted account'));
    await tester.pumpAndSettle();
    expect(find.text('This customer has deleted their account.'), findsOneWidget);
    expect(find.text('Call'), findsNothing);
    expect(find.text('Email'), findsNothing);
  });

  testWidgets('US106: a failed load can be tried again', (tester) async {
    final repo = FakeAdminRepo()..failReports = true;
    await pump(tester, repo, const AdminReportsScreen());
    expect(find.text('Couldn\'t load the reports'), findsOneWidget);
    repo.failReports = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('No problem reports'), findsOneWidget);
  });

  testWidgets('US106: the overview counts open reports and opens them', (tester) async {
    final repo = FakeAdminRepo()..reports = [problemReport('a'), problemReport('b'), problemReport('c', sorted: true)];
    await pump(tester, repo, const AdminHomeScreen());
    final tile = find.text('2 problem reports to sort out');
    await tester.scrollUntilVisible(tile, 100, scrollable: find.byType(Scrollable).first);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(find.text('Problem reports'), findsOneWidget);
  });

  testWidgets('US106: a failed check never says there are no reports', (tester) async {
    await pump(tester, FakeAdminRepo()..failReports = true..attention = AdminAttention.none, const AdminHomeScreen());
    expect(find.text('Couldn\'t check problem reports', skipOffstage: false), findsOneWidget);
    expect(find.text('No open problem reports', skipOffstage: false), findsNothing);
  });
}
