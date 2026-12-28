// US98: the booking history screen.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/model/barber_booking_model.dart';
import 'package:haircut_appointment_booking_system/screens/barber_appointment_details_screen.dart';
import 'package:haircut_appointment_booking_system/screens/barber_booking_history_screen.dart';
import 'package:haircut_appointment_booking_system/viewmodel/barber_booking_view_model.dart';
import 'package:provider/provider.dart';

import 'barber_booking_view_model_test.dart' show FakeBookingRepo, booking;

class _BrokenRepo extends FakeBookingRepo {
  bool broken = true;
  @override
  Future<List<BarberBookingModel>> getBookingsForDates(String barberId, List<String> dates) async {
    if (broken) throw Exception('unavailable');
    return super.getBookingsForDates(barberId, dates);
  }
}

void main() {
  final today = DateTime.utc(2026, 12, 28);

  Future<void> pumpHistory(WidgetTester tester, FakeBookingRepo repo) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ChangeNotifierProvider(
      // The details screen reads this one.
      create: (_) => BarberBookingViewModel(bookingRepo: repo),
      child: MaterialApp(home: BarberBookingHistoryScreen(barberId: 's1', repo: repo, today: () => today)),
    ));
    await tester.pumpAndSettle();
  }

  FakeBookingRepo sample() => FakeBookingRepo()
    ..saved = [
      booking('Sita', '2026-12-28', 600, status: 'completed'),
      booking('Hari', '2026-12-27', 660, status: 'noShow'),
      booking('Ram', '2026-12-21', 600, status: 'cancelled'),
      booking('Gita', '2026-12-21', 540),
      booking('Old', '2026-11-10', 600, status: 'completed'),
    ];

  testWidgets('groups past bookings by day with a summary', (tester) async {
    await pumpHistory(tester, sample());
    expect(find.text('The last 30 days'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Yesterday'), findsOneWidget);
    expect(find.text('Monday, 21 December'), findsOneWidget);
    expect(find.text('2 bookings'), findsOneWidget);
    expect(find.text('Customer Sita'), findsOneWidget);
    expect(find.text('Not marked'), findsOneWidget);
    expect(find.text('1 booking was never marked done or no-show.'), findsOneWidget);
    expect(find.text('Customer Old'), findsNothing); // older than 30 days
  });

  testWidgets('filters by outcome', (tester) async {
    await pumpHistory(tester, sample());
    await tester.tap(find.text('No-show 1'));
    await tester.pumpAndSettle();
    expect(find.text('Customer Hari'), findsOneWidget);
    expect(find.text('Customer Sita'), findsNothing);
  });

  testWidgets('show older brings in the month before', (tester) async {
    await pumpHistory(tester, sample());
    await tester.tap(find.text('Show older bookings'));
    await tester.pumpAndSettle();
    expect(find.text('The last 60 days'), findsOneWidget);
    expect(find.text('Customer Old'), findsOneWidget);
  });

  testWidgets('tapping a booking opens its details without actions', (tester) async {
    await pumpHistory(tester, sample());
    await tester.tap(find.text('Customer Hari'));
    await tester.pumpAndSettle();
    final details = tester.widget<BarberAppointmentDetailsScreen>(find.byType(BarberAppointmentDetailsScreen));
    expect(details.canUpdate, isFalse);
  });

  testWidgets('nothing yet shows a short note', (tester) async {
    await pumpHistory(tester, FakeBookingRepo());
    expect(find.text('No past bookings in these days yet.'), findsOneWidget);
  });

  testWidgets('a failed load can be tried again', (tester) async {
    final repo = _BrokenRepo()..saved = [booking('Sita', '2026-12-27', 600, status: 'completed')];
    await pumpHistory(tester, repo);
    expect(find.text('Try again'), findsOneWidget);
    repo.broken = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Customer Sita'), findsOneWidget);
  });
}
