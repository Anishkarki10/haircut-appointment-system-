import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:haircut_appointment_booking_system/model/admin_booking.dart';
import 'package:haircut_appointment_booking_system/screens/admin_booking_details_screen.dart';
import 'package:haircut_appointment_booking_system/screens/admin_bookings_screen.dart';
import 'package:haircut_appointment_booking_system/viewmodel/admin_bookings_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/admin_recent_bookings_view_model.dart';

import 'admin_dashboard_test.dart' show FakeAdminRepo;
import 'admin_recent_bookings_view_model_test.dart' show recentBooking;

Future<void> pumpTab(WidgetTester tester, FakeAdminRepo repo) async {
  tester.view.physicalSize = const Size(360, 690);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => AdminBookingsViewModel(adminRepo: repo)),
      ChangeNotifierProvider(create: (_) => AdminRecentBookingsViewModel(adminRepo: repo)),
    ],
    child: const MaterialApp(home: AdminBookingsScreen()),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('US87: the list shows number, customer, salon and status, and opens details', (tester) async {
    await pumpTab(tester, FakeAdminRepo()..recent = [recentBooking(0, status: 'completed')]);
    expect(find.text('KT-ID0000'), findsOneWidget);
    expect(find.text('Sita'), findsOneWidget);
    expect(find.text('Fade Lab'), findsOneWidget);
    // The filter chip and the booking's own label.
    expect(find.text('Completed'), findsNWidgets(2));
    await tester.tap(find.text('Sita'));
    await tester.pumpAndSettle();
    expect(find.text('Booking details'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('US87: search with no match says how many were checked', (tester) async {
    await pumpTab(tester, FakeAdminRepo()..recent = [recentBooking(0), recentBooking(1)]);
    await tester.enterText(find.byType(TextField), 'nobody');
    await tester.pumpAndSettle();
    expect(find.text('No matching bookings'), findsOneWidget);
    expect(find.text('Nothing fits in the newest 2 bookings.'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('Sita'), findsNWidgets(2));
  });

  testWidgets('US87: a full reference opens an older booking', (tester) async {
    final old = recentBooking(9999, id: 'aB3dE9xxxxxxxxxxxxxx', customer: 'Old Customer');
    await pumpTab(tester, FakeAdminRepo()
      ..recent = [recentBooking(0)]
      ..archived = [old]);
    await tester.enterText(find.byType(TextField), old.id);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Find this reference'));
    await tester.pumpAndSettle();
    expect(find.text('Booking details'), findsOneWidget);
    expect(find.text('KT-AB3DE9'), findsOneWidget);
  });

  testWidgets('US87: a failed load can be tried again', (tester) async {
    final repo = FakeAdminRepo()
      ..fail = true
      ..recent = [recentBooking(0)];
    await pumpTab(tester, repo);
    expect(find.text('Couldn\'t load recent bookings'), findsOneWidget);
    repo.fail = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Sita'), findsOneWidget);
  });

  testWidgets('US87: show older bookings loads the next page', (tester) async {
    await pumpTab(tester, FakeAdminRepo()
      ..recent = [for (var i = 0; i < 31; i++) recentBooking(i, customer: 'Customer $i')]);
    final list = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.text('Show older bookings'), 600, scrollable: list);
    await tester.tap(find.text('Show older bookings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Customer 30'), 300, scrollable: list);
    expect(find.text('Show older bookings'), findsNothing);
  });

  testWidgets('US87: details explain a cancellation and copy the number', (tester) async {
    tester.view.physicalSize = const Size(360, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));
    await tester.pumpWidget(MaterialApp(
      home: AdminBookingDetailsScreen(
        booking: AdminBooking(
          id: 'aB3dE9xxxxxxxxxxxxxx',
          shopName: 'Fade Lab',
          customerName: 'Sita',
          customerPhone: '9841000000',
          service: 'Haircut',
          price: 500,
          date: '2026-12-31',
          startMinute: 600,
          status: 'cancelled',
          cancelledBy: 'salon',
          cancelReason: 'Barber is ill',
          createdAt: DateTime.utc(2026, 12, 30, 4),
          cancelledAt: DateTime.utc(2026, 12, 30, 5),
        ),
      ),
    ));
    expect(find.text('Cancelled by the salon'), findsOneWidget);
    expect(find.text('Barber is ill'), findsOneWidget);
    expect(find.text('30 Dec 2026, 10:45 AM'), findsOneWidget);
    expect(find.text('10:00 AM – 10:30 AM (30 min)'), findsOneWidget);
    expect(find.text('Call customer'), findsOneWidget);
    await tester.tap(find.byTooltip('Copy booking number'));
    await tester.pump();
    expect(copied, 'KT-AB3DE9');
    expect(tester.takeException(), isNull);
  });
}
