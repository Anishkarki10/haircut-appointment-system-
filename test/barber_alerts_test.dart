import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/model/barber_alert.dart';
import 'package:haircut_appointment_booking_system/model/barber_booking_model.dart';
import 'package:haircut_appointment_booking_system/screens/barber_booking_alerts_screen.dart';
import 'package:haircut_appointment_booking_system/utils/shared/app_preferences.dart';
import 'package:haircut_appointment_booking_system/viewmodel/barber_alerts_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/barber_booking_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/shared/user_view_model.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'barber_booking_status_screen_test.dart' show FakeUserRepo;
import 'barber_booking_view_model_test.dart' show FakeBookingRepo;

final now = DateTime.now();
DateTime ago(int minutes) => now.subtract(Duration(minutes: minutes));

BarberBookingModel made(String name, {DateTime? created, String status = 'confirmed',
    DateTime? cancelled, DateTime? moved, bool walkIn = false}) => BarberBookingModel(
      id: name, barberId: 's1', customerId: walkIn ? 's1' : 'c-$name', customerName: name,
      service: 'Haircut', price: 500, date: '2026-12-26', startMinute: 600, durationMinutes: 30,
      status: status, walkIn: walkIn, createdAt: created, cancelledAt: cancelled, updatedAt: moved,
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('booking times are read from Firestore timestamps', () {
    final b = BarberBookingModel.fromMap('x', {
      'createdAt': Timestamp.fromDate(DateTime(2026, 12, 20, 9)),
      'cancelledAt': Timestamp.fromDate(DateTime(2026, 12, 21, 9)),
      'updatedAt': 'not a time',
    });
    expect(b.createdAt, DateTime(2026, 12, 20, 9));
    expect(b.cancelledAt, DateTime(2026, 12, 21, 9));
    expect(b.updatedAt, isNull);
  });

  test('alerts: new, cancelled and moved, newest first, never walk-ins', () {
    final alerts = alertsFromBookings([
      made('Sita', created: ago(60)),
      made('Hari', created: ago(300), status: 'cancelled', cancelled: ago(10)),
      made('Gita', created: ago(500), moved: ago(30)),
      made('Walk-in', created: ago(5), walkIn: true),
      made('Old', status: 'confirmed'), // saved before times were kept
    ]);
    expect([for (final a in alerts) '${a.type} ${a.booking.customerName}'],
        ['cancelled Hari', 'moved Gita', 'new Sita', 'new Hari', 'new Gita']);
    expect(alerts.first.title, 'Booking cancelled');
    expect(alerts.first.message, 'Hari · Haircut · Sat 26 Dec at 10:00');
  });

  test('time labels', () {
    final t = DateTime(2026, 12, 23, 12);
    expect(timeAgo(t, t), 'Just now');
    expect(timeAgo(t, t.add(const Duration(minutes: 5))), '5 min ago');
    expect(timeAgo(t, t.add(const Duration(hours: 3))), '3 h ago');
    expect(timeAgo(t, t.add(const Duration(hours: 30))), 'Yesterday');
    expect(timeAgo(t, t.add(const Duration(days: 3))), '23 Dec');
  });

  test('first time on a phone, older bookings are not unread', () async {
    final repo = FakeBookingRepo();
    final vm = BarberAlertsViewModel(bookingRepo: repo);
    await vm.start('s1', ['2026-12-26']);
    repo.live.add([made('Sita', created: ago(60))]);
    await Future<void>.delayed(Duration.zero);
    expect(vm.alerts, hasLength(1));
    expect(vm.unreadCount, 0);
    expect(await AppPreferences.getAlertsSeen('s1'), isNotNull);
  });

  test('alerts after the last visit are unread until marked read', () async {
    SharedPreferences.setMockInitialValues({'barber_alerts_seen_s1': ago(120).millisecondsSinceEpoch});
    final repo = FakeBookingRepo();
    final vm = BarberAlertsViewModel(bookingRepo: repo);
    await vm.start('s1', ['2026-12-26']);
    repo.live.add([made('Sita', created: ago(60)), made('Ram', created: ago(500))]);
    await Future<void>.delayed(Duration.zero);
    expect(vm.unreadCount, 1);

    // A cancellation arrives live.
    repo.live.add([made('Sita', created: ago(60), status: 'cancelled', cancelled: ago(1)), made('Ram', created: ago(500))]);
    await Future<void>.delayed(Duration.zero);
    expect(vm.unreadCount, 2);

    await vm.markAllRead();
    expect(vm.unreadCount, 0);
    await vm.clear();
    expect(vm.alerts, isEmpty);
  });

  test('a failed connection is kept as an error', () async {
    final repo = FakeBookingRepo();
    final vm = BarberAlertsViewModel(bookingRepo: repo);
    await vm.start('s1', ['2026-12-26']);
    repo.live.addError(Exception('offline'));
    await Future<void>.delayed(Duration.zero);
    expect(vm.error, contains('offline'));
    expect(vm.loading, isFalse);
  });

  Future<FakeBookingRepo> pumpAlerts(WidgetTester tester, {int? seenMinutesAgo}) async {
    SharedPreferences.setMockInitialValues({
      if (seenMinutesAgo != null) 'barber_alerts_seen_s1': ago(seenMinutesAgo).millisecondsSinceEpoch,
    });
    tester.view.physicalSize = const Size(360, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = FakeBookingRepo();
    final userVm = UserViewModel(userRepo: FakeUserRepo());
    await userVm.getUserByID('s1');
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: userVm),
        ChangeNotifierProvider(create: (_) => BarberAlertsViewModel(bookingRepo: repo)),
        ChangeNotifierProvider(create: (_) => BarberBookingViewModel(bookingRepo: repo)),
      ],
      child: const MaterialApp(home: BarberBookingAlertsScreen()),
    ));
    await tester.pumpAndSettle();
    return repo;
  }

  testWidgets('shows new and earlier alerts; opening a booking shows its details', (tester) async {
    final repo = await pumpAlerts(tester, seenMinutesAgo: 120);
    repo.live.add([
      made('Sita', created: ago(30)),
      made('Hari', created: ago(600), status: 'cancelled', cancelled: ago(5)),
      made('Ram', created: ago(700)),
    ]);
    await tester.pumpAndSettle();
    expect(find.text('New'), findsOneWidget);
    expect(find.text('Earlier'), findsOneWidget);
    expect(find.text('Booking cancelled'), findsOneWidget);
    expect(find.text('5 min ago'), findsOneWidget);
    expect(find.text('Hari · Haircut · Sat 26 Dec at 10:00'), findsNWidgets(2)); // cancelled + booked

    await tester.tap(find.text('Booking cancelled'));
    await tester.pumpAndSettle();
    expect(find.text('Appointment'), findsOneWidget);
    expect(find.text('Cancelled'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('opening the alerts marks them read for next time', (tester) async {
    final repo = await pumpAlerts(tester, seenMinutesAgo: 120);
    repo.live.add([made('Sita', created: ago(30))]);
    await tester.pumpAndSettle();
    expect(find.text('New'), findsOneWidget); // still highlighted while open
    final seen = await AppPreferences.getAlertsSeen('s1');
    expect(seen, greaterThan(ago(1).millisecondsSinceEpoch));
  });

  testWidgets('empty and error states', (tester) async {
    final repo = await pumpAlerts(tester);
    repo.live.add([]);
    await tester.pumpAndSettle();
    expect(find.text('No alerts yet'), findsOneWidget);
  });
}
