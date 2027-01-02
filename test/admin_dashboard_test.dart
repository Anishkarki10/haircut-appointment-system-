import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:haircut_appointment_booking_system/model/admin_booking.dart';
import 'package:haircut_appointment_booking_system/model/admin_problem_report.dart';
import 'package:haircut_appointment_booking_system/model/admin_stats.dart';
import 'package:haircut_appointment_booking_system/model/barber_schedule_model.dart';
import 'package:haircut_appointment_booking_system/model/user_model.dart';
import 'package:haircut_appointment_booking_system/repo/admin_repo.dart';
import 'package:haircut_appointment_booking_system/repo/user_repo.dart';
import 'package:haircut_appointment_booking_system/screens/admin_home_screen.dart';
import 'package:haircut_appointment_booking_system/viewmodel/admin_bookings_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/admin_conflicts_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/admin_dashboard_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/admin_recent_bookings_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/admin_reports_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/registration_review_view_model.dart';
import 'package:haircut_appointment_booking_system/widgets/admin_bottom_navbar.dart';

// In-memory admin figures so the tests don't touch Firebase.
class FakeAdminRepo implements AdminRepo {
  AdminStats stats = const AdminStats(totalBookings: 12500, registeredShops: 14, registeredUsers: 230);
  AdminAttention attention = AdminAttention.none;
  List<AdminBooking> today = [];
  bool fail = false;
  List<String> askedDates = [];

  @override
  Future<AdminStats> getStats() async {
    if (fail) throw Exception('permission-denied');
    return stats;
  }

  @override
  Future<List<int>> bookingsPerDay(List<String> dates) async {
    askedDates = dates;
    return [for (int i = 0; i < dates.length; i++) i];
  }

  @override
  Future<AdminAttention> getAttention(String today) async => attention;

  @override
  Future<List<AdminBooking>> bookingsOn(String date) async => today;

  // US #87: every booking, newest first, paged like Firestore.
  List<AdminBooking> recent = [];
  @override
  Future<List<AdminBooking>> recentBookings({DateTime? before, int limit = 30}) async {
    if (fail) throw Exception('permission-denied');
    return recent
        .where((b) => before == null || !b.createdAt!.isAfter(before))
        .take(limit)
        .toList();
  }

  // Bookings only a full reference can find, older than the pages above.
  List<AdminBooking> archived = [];
  @override
  Future<AdminBooking?> findBooking(String id) async {
    if (fail) throw Exception('permission-denied');
    return [...recent, ...archived].where((b) => b.id == id).firstOrNull;
  }

  // US106: problem reports, and the customers who sent them.
  List<AdminProblemReport> reports = [];
  bool failReports = false;
  @override
  Future<List<AdminProblemReport>> problemReports() async {
    if (fail || failReports) throw Exception('permission-denied');
    return reports;
  }

  Map<String, AdminReportCustomer> customers = {};
  @override
  Future<Map<String, AdminReportCustomer>> reportCustomers(Set<String> ids) async =>
      {for (final id in ids) if (customers[id] != null) id: customers[id]!};

  Map<String, bool> sorted = {}; // report id -> what it was last set to
  @override
  Future<void> setReportSorted(AdminProblemReport report, bool sorted) async {
    if (fail) throw Exception('permission-denied');
    this.sorted[report.id] = sorted;
  }

  // US38: no-shows the dashboard loads, and the dates it asked for.
  List<AdminBooking> noShows = [];
  List<String> noShowDates = [];
  @override
  Future<List<AdminBooking>> noShowsOn(List<String> dates) async {
    noShowDates = dates;
    return noShows;
  }

  List<AdminBooking> active = [];
  List<String> activeDates = [];

  @override
  Future<List<AdminBooking>> activeBookingsOn(List<String> dates) async {
    activeDates = dates;
    return active;
  }

  Map<String, BarberScheduleModel> schedules = {};

  // Cancelled booking id -> reason, and the blocks kept for it.
  Map<String, String> cancelled = {};
  Map<String, Set<int>> kept = {};

  @override
  Future<void> cancelBooking(AdminBooking booking, String reason, {Set<int> keepBlocks = const {}}) async {
    if (fail) throw Exception('permission-denied');
    cancelled[booking.id] = reason;
    kept[booking.id] = keepBlocks;
  }

  @override
  Future<Map<String, BarberScheduleModel>> schedulesFor(Set<String> barberIds) async =>
      {for (final id in barberIds) if (schedules[id] != null) id: schedules[id]!};
}

// Only the pending list is needed for the approvals tab.
class FakePendingRepo implements UserRepo {
  List<UserModel> pending = [];

  @override
  Future<List<UserModel>> getPendingBarbers() async => pending;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

UserModel pendingSalon(String id) => UserModel(
      id: id,
      firstName: 'Ram',
      lastName: 'Thapa',
      contact: '',
      email: '$id@test.com',
      role: 'barber',
      shopName: '$id Salon',
    );

void main() {
  group('AdminDashboardViewModel', () {
    test('loads the figures, the last 7 days and the alerts', () async {
      final repo = FakeAdminRepo()
        ..attention = const AdminAttention(pausedShops: 2, cancelledToday: 1);
      final vm = AdminDashboardViewModel(adminRepo: repo);

      expect(await vm.load(), isTrue);
      expect(vm.loaded, isTrue);
      expect(vm.stats.totalBookings, 12500);
      expect(vm.week.length, 7);
      expect(repo.askedDates.length, 7);
      // Oldest first, ending today.
      expect(repo.askedDates.toSet().length, 7);
      expect(repo.askedDates.first.compareTo(repo.askedDates.last), lessThan(0));
      expect(vm.week.last.count, 6);
      expect(vm.attention.pausedShops, 2);
    });

    test('a failed load keeps the error and stays unloaded', () async {
      final vm = AdminDashboardViewModel(adminRepo: FakeAdminRepo()..fail = true);
      expect(await vm.load(), isFalse);
      expect(vm.loaded, isFalse);
      expect(vm.error, contains('permission-denied'));
    });

    test('clear forgets everything for the next admin', () async {
      final vm = AdminDashboardViewModel(adminRepo: FakeAdminRepo());
      await vm.load();
      vm.clear();
      expect(vm.loaded, isFalse);
      expect(vm.week, isEmpty);
      expect(vm.stats.totalBookings, 0);
    });
  });

  group('AdminBooking', () {
    test('reads the start time and status for the list', () {
      final booking = AdminBooking.fromMap('x', {
        'shopName': 'Fade Lab',
        'customerName': 'Sita',
        'service': 'Haircut',
        'price': 500,
        'date': '2026-12-20',
        'startMinute': 780,
        'status': 'noShow',
      });
      expect(booking.startLabel, '1:00 PM');
      expect(booking.statusLabel, 'No-show');
      expect(AdminBooking.fromMap('y', {'startMinute': 0}).startLabel, '12:00 AM');
    });
  });

  group('AdminBottomNavbar', () {
    Future<void> pumpNavbar(WidgetTester tester, int pending) {
      return tester.pumpWidget(MaterialApp(
        home: Scaffold(
          bottomNavigationBar: AdminBottomNavbar(
            currentIndex: 0,
            onTap: (_) {},
            pendingCount: pending,
          ),
        ),
      ));
    }

    testWidgets('shows how many salons are waiting', (tester) async {
      await pumpNavbar(tester, 3);
      expect(find.text('3'), findsOneWidget);
    });

    testWidgets('hides the badge when nobody is waiting', (tester) async {
      await pumpNavbar(tester, 0);
      expect(find.text('0'), findsNothing);
    });
  });

  group('AdminHomeScreen', () {
    Future<void> pumpHome(WidgetTester tester, FakeAdminRepo admin, List<UserModel> pending) async {
      final users = FakePendingRepo()..pending = pending;
      await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AdminDashboardViewModel(adminRepo: admin)),
          ChangeNotifierProvider(create: (_) => AdminBookingsViewModel(adminRepo: admin)),
          ChangeNotifierProvider(create: (_) => AdminRecentBookingsViewModel(adminRepo: admin)),
          ChangeNotifierProvider(create: (_) => AdminReportsViewModel(adminRepo: admin)),
          ChangeNotifierProvider(create: (_) => AdminConflictsViewModel(adminRepo: admin)),
          ChangeNotifierProvider(create: (_) => RegistrationReviewViewModel(userRepo: users)),
        ],
        child: const MaterialApp(home: AdminHomeScreen()),
      ));
      await tester.pumpAndSettle();
    }

    testWidgets('overview shows the figures and an all clear panel', (tester) async {
      await pumpHome(tester, FakeAdminRepo(), []);
      expect(find.text('Overview'), findsWidgets);
      expect(find.text('12,500'), findsOneWidget);
      expect(find.text('14'), findsOneWidget);
      expect(find.text('230'), findsOneWidget);
      await tester.scrollUntilVisible(find.textContaining('All clear'), 200);
      expect(find.textContaining('All clear'), findsOneWidget);
    });

    testWidgets('pending approvals tile opens the approvals tab', (tester) async {
      await pumpHome(tester, FakeAdminRepo(), [pendingSalon('a'), pendingSalon('b')]);
      await tester.scrollUntilVisible(find.text('2 salons waiting for approval'), 200);
      await tester.tap(find.text('2 salons waiting for approval'));
      await tester.pumpAndSettle();
      expect(find.text('Pending approvals'), findsOneWidget);
      expect(find.text('a Salon'), findsOneWidget);
    });

    testWidgets('cancelled bookings tile opens the bookings tab', (tester) async {
      final admin = FakeAdminRepo()
        ..attention = const AdminAttention(pausedShops: 0, cancelledToday: 1)
        ..today = [
          AdminBooking.fromMap('x', {
            'shopName': 'Fade Lab',
            'customerName': 'Sita',
            'service': 'Haircut',
            'startMinute': 600,
            'status': 'cancelled',
          }),
        ];
      await pumpHome(tester, admin, []);
      await tester.scrollUntilVisible(find.text('1 booking cancelled or missed today'), 200);
      await tester.tap(find.text('1 booking cancelled or missed today'));
      await tester.pumpAndSettle();
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Fade Lab'), findsOneWidget);
      expect(find.text('Cancelled'), findsOneWidget);
    });

    testWidgets('overview fits a small phone', (tester) async {
      tester.view.physicalSize = const Size(360, 690);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final admin = FakeAdminRepo()
        ..attention = const AdminAttention(pausedShops: 3, cancelledToday: 12);
      await pumpHome(tester, admin, [pendingSalon('a')]);
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(ListView).first, const Offset(0, -600));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('bottom navbar switches tabs', (tester) async {
      await pumpHome(tester, FakeAdminRepo(), []);
      await tester.tap(find.text('Bookings').last);
      await tester.pumpAndSettle();
      expect(find.text('No bookings yet'), findsOneWidget);
      await tester.tap(find.text('By day'));
      await tester.pumpAndSettle();
      expect(find.text('Nothing booked yet'), findsOneWidget);
      await tester.tap(find.text('Approvals'));
      await tester.pumpAndSettle();
      expect(find.text('All caught up'), findsOneWidget);
    });
  });
}
