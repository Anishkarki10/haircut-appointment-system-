// US38: the admin sees who missed their bookings in the last 30 days.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:haircut_appointment_booking_system/model/admin_booking.dart';
import 'package:haircut_appointment_booking_system/model/admin_no_show.dart';
import 'package:haircut_appointment_booking_system/screens/admin_home_screen.dart';
import 'package:haircut_appointment_booking_system/viewmodel/admin_bookings_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/admin_conflicts_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/admin_dashboard_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/admin_recent_bookings_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/admin_reports_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/registration_review_view_model.dart';

import 'admin_dashboard_test.dart' show FakeAdminRepo, FakePendingRepo;

AdminBooking missed(String customer, String date, {String shop = 'Fade Lab', bool walkIn = false,
        String status = 'noShow'}) =>
    AdminBooking.fromMap('$customer-$date', {
      'customerId': customer, 'customerName': customer == 'c1' ? 'Gita Rai' : 'Hari Thapa',
      'customerPhone': customer == 'c1' ? '+9779800000001' : '', 'shopName': shop,
      'service': 'Haircut', 'date': date, 'startMinute': 600, 'status': status, 'walkIn': walkIn,
    });

void main() {
  group('groupNoShows', () {
    test('groups by customer, most missed first, latest booking first', () {
      final customers = groupNoShows([
        missed('c2', '2026-12-20'),
        missed('c1', '2026-12-01'),
        missed('c1', '2026-12-18', shop: 'Style Salon'),
      ]);
      expect([for (final c in customers) c.name], ['Gita Rai', 'Hari Thapa']);
      expect(customers.first.repeat, isTrue);
      expect(customers.first.missed.first.shopName, 'Style Salon');
      expect(customers.last.repeat, isFalse);
    });

    test('walk-ins and other statuses are left out', () {
      expect(groupNoShows([
        missed('s1', '2026-12-20', walkIn: true),
        missed('c1', '2026-12-20', status: 'cancelled'),
      ]), isEmpty);
    });
  });

  test('the dashboard asks for the last 30 days and counts repeats', () async {
    final repo = FakeAdminRepo()..noShows = [missed('c1', '2026-12-01'), missed('c1', '2026-12-02'), missed('c2', '2026-12-03')];
    final vm = AdminDashboardViewModel(adminRepo: repo);
    await vm.load();
    expect(repo.noShowDates, hasLength(30));
    expect(repo.noShowDates.first.compareTo(repo.noShowDates.last), greaterThan(0)); // today first
    expect([vm.noShowCount, vm.repeatNoShows], [3, 1]);
    vm.clear();
    expect(vm.noShows, isEmpty);
  });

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

  testWidgets('the attention tile opens the no-shows list', (tester) async {
    await pumpHome(tester, FakeAdminRepo()
      ..noShows = [missed('c1', '2026-12-01'), missed('c1', '2026-12-18'), missed('c2', '2026-12-20')]);
    await tester.scrollUntilVisible(find.text('3 no-shows in the last 30 days'), 200);
    expect(find.text('1 customer missed more than once'), findsOneWidget);
    await tester.tap(find.text('3 no-shows in the last 30 days'));
    await tester.pumpAndSettle();
    expect(find.text('No-shows'), findsOneWidget);
    expect(find.text('Last 30 days · 3 missed by 2 customers'), findsOneWidget);
    expect(find.text('Repeat · 2 missed'), findsOneWidget);
    expect(find.text('+9779800000001'), findsOneWidget);
    expect(find.text('No phone saved'), findsOneWidget);
    expect(find.text('18 Dec · 10:00 AM · Fade Lab'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('no tile when nobody missed a booking', (tester) async {
    await pumpHome(tester, FakeAdminRepo());
    expect(find.textContaining('no-show'), findsNothing);
  });
}
