import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/model/barber_booking_model.dart';
import 'package:haircut_appointment_booking_system/screens/barber_appointment_details_screen.dart';
import 'package:haircut_appointment_booking_system/viewmodel/barber_booking_view_model.dart';
import 'package:provider/provider.dart';

import 'barber_booking_view_model_test.dart' show FakeBookingRepo, booking;

// Opens the details page from a button, so the test can read what it returns.
Future<List<String?>> pumpDetails(WidgetTester tester, BarberBookingModel b,
    {bool canUpdate = false, List<BarberBookingModel> history = const [], bool failVisits = false,
    double width = 360, FakeBookingRepo? fake, String? barberName}) async {
  tester.view.physicalSize = Size(width, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = (fake ?? FakeBookingRepo())
    ..saved = [...history, b]
    ..failVisits = failVisits;
  // Like the Today tab, the booking is already in the view model's list.
  final vm = BarberBookingViewModel(bookingRepo: repo);
  await vm.getBookingsByDate(b.barberId, b.date);
  final results = <String?>[];
  await tester.pumpWidget(ChangeNotifierProvider.value(
    value: vm,
    child: MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          child: const Text('open'),
          onPressed: () async => results.add(await Navigator.of(context).push<String>(MaterialPageRoute(
            builder: (_) => BarberAppointmentDetailsScreen(booking: b, canUpdate: canUpdate, barberName: barberName),
          ))),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return results;
}

BarberBookingModel sita({String notes = 'Keep the length on top', String phone = '+977 9800000000'}) =>
    BarberBookingModel(
      id: 'now', barberId: 's1', customerId: 'c1', customerName: 'Sita Shrestha', customerPhone: phone,
      service: 'Haircut, Beard trim', price: 750, date: '2026-12-23', startMinute: 780,
      durationMinutes: 45, status: 'confirmed', notes: notes,
    );

void main() {
  testWidgets('shows the real booking, not sample data', (tester) async {
    await pumpDetails(tester, sita());
    expect(find.text('Sita Shrestha'), findsOneWidget);
    expect(find.text('+977 9800000000'), findsOneWidget);
    expect(find.text('Wednesday, 23 December'), findsOneWidget);
    expect(find.text('13:00 – 13:45  ·  45 min'), findsOneWidget);
    expect(find.text('Haircut, Beard trim'), findsOneWidget);
    expect(find.text('Rs. 750'), findsOneWidget);
    expect(find.text('Keep the length on top'), findsOneWidget);
    expect(find.text('Call Sita'), findsOneWidget);
    for (final sample in ['Noah Williams', '07123 456789', 'Classic cut', 'Rs. 22']) {
      expect(find.text(sample), findsNothing);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('no notes or phone: those parts are left out', (tester) async {
    await pumpDetails(tester, sita(notes: '  ', phone: ''));
    expect(find.text('Customer notes'), findsNothing);
    expect(find.text('No phone number'), findsOneWidget);
    expect(find.textContaining('Call'), findsNothing);
  });

  testWidgets('past visits list earlier bookings with a total paid', (tester) async {
    await pumpDetails(tester, sita(), history: [
      booking('a', '2026-11-02', 600),
      booking('b', '2026-10-01', 600, status: 'completed'),
      booking('c', '2026-09-01', 600, status: 'noShow'),
      booking('d', '2026-12-30', 600),
    ]);
    expect(find.text('3 visits · Rs. 500 paid'), findsOneWidget);
    expect(find.text('1 Sep 2026'), findsOneWidget);
    expect(find.text('No-show'), findsOneWidget);
    expect(find.text('30 Dec 2026'), findsNothing); // later, not past
  });

  testWidgets('a first-time customer is shown as such', (tester) async {
    await pumpDetails(tester, sita());
    expect(find.text('First visit to your salon'), findsOneWidget);
  });

  testWidgets('a failed history load can be retried', (tester) async {
    await pumpDetails(tester, sita(), failVisits: true);
    expect(find.text("Couldn't load past visits."), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('walk-ins show a badge and no past visits', (tester) async {
    final walkIn = BarberBookingModel(id: 'w', barberId: 's1', customerId: 's1', customerName: 'Walk-in',
        service: 'Haircut', price: 500, date: '2026-12-23', startMinute: 600, durationMinutes: 30,
        status: 'confirmed', walkIn: true);
    await pumpDetails(tester, walkIn);
    expect(find.text('Walk-in'), findsNWidgets(2)); // name and badge
    expect(find.text('Past visits'), findsNothing);
  });

  testWidgets('before it starts, explains when it can be marked', (tester) async {
    await pumpDetails(tester, sita());
    expect(find.text('Completed'), findsNothing);
    expect(find.text('You can mark this booking once it starts at 13:00.'), findsOneWidget);
  });

  testWidgets('once started, Completed and No-show return the new status', (tester) async {
    final results = await pumpDetails(tester, sita(), canUpdate: true);
    await tester.tap(find.text('Completed'));
    await tester.pumpAndSettle();
    expect(results, ['completed']);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('No-show'));
    await tester.pumpAndSettle();
    expect(results, ['completed', 'noShow']);
  });

  testWidgets('long names and services fit a small phone with big text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final b = sita()
      ..customerName = 'Shreejana Maharjan Bajracharya Shrestha'
      ..service = List.filled(6, 'Keratin treatment').join(', ');
    await pumpDetails(tester, b, canUpdate: true, width: 320);
    expect(tester.takeException(), isNull);
  });

  // ---- US37: the salon cancels with a reason ----
  BarberBookingModel later({String status = 'confirmed'}) => BarberBookingModel(
        id: 'later', barberId: 's1', customerId: 'c1', customerName: 'Hari Thapa', service: 'Haircut',
        price: 500, date: '2099-01-01', startMinute: 600, durationMinutes: 30, status: status,
      );

  testWidgets('a future booking can be cancelled with a reason', (tester) async {
    final repo = FakeBookingRepo();
    final b = later();
    final results = await pumpDetails(tester, b, fake: repo);
    await tester.tap(find.text('Cancel booking'));
    await tester.pumpAndSettle();
    expect(find.text("Cancel Hari's booking?"), findsOneWidget);

    // A reason is required.
    await tester.tap(find.text('Cancel booking').last);
    await tester.pumpAndSettle();
    expect(find.text('Tell the customer why'), findsOneWidget);
    expect(repo.cancelledReason, isNull);

    await tester.tap(find.text('The barber is ill today.'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel booking').last);
    await tester.pumpAndSettle();
    expect(repo.cancelledReason, 'The barber is ill today.');
    expect(results, ['cancelled']);
    expect(b.status, 'cancelled');
    expect(b.cancelReason, 'The barber is ill today.');
  });

  testWidgets('Keep booking changes nothing', (tester) async {
    final repo = FakeBookingRepo();
    final results = await pumpDetails(tester, later(), fake: repo);
    await tester.tap(find.text('Cancel booking'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep booking'));
    await tester.pumpAndSettle();
    expect(repo.cancelledReason, isNull);
    expect(results, isEmpty);
    expect(find.text('Appointment'), findsOneWidget);
  });

  testWidgets('a failed cancel explains and keeps the booking', (tester) async {
    final repo = FakeBookingRepo()..failCancel = true;
    final b = later();
    final results = await pumpDetails(tester, b, fake: repo);
    await tester.tap(find.text('Cancel booking'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('cancel-reason')), 'Closed for a family event');
    await tester.tap(find.text('Cancel booking').last);
    await tester.pumpAndSettle();
    expect(find.text('Booking not cancelled'), findsOneWidget);
    expect(results, isEmpty);
    expect(b.status, 'confirmed');
  });

  testWidgets('started or finished bookings have no Cancel button', (tester) async {
    await pumpDetails(tester, sita(), canUpdate: true);
    expect(find.text('Cancel booking'), findsNothing);
  });

  testWidgets('a cancelled booking shows who cancelled and why', (tester) async {
    final b = later(status: 'cancelled')
      ..cancelledBy = 'salon'
      ..cancelReason = 'The salon has to close that day.';
    await pumpDetails(tester, b);
    expect(find.text('You cancelled this booking'), findsOneWidget);
    expect(find.text('Reason: The salon has to close that day.'), findsOneWidget);
    expect(find.text('Cancel booking'), findsNothing);
  });

  test('only bookings that have not started can be cancelled', () {
    final now = DateTime(2099, 1, 1, 9, 59);
    expect(BarberBookingViewModel.canCancel(later(), now), isTrue);
    expect(BarberBookingViewModel.canCancel(later(), DateTime(2099, 1, 1, 10)), isFalse);
    expect(BarberBookingViewModel.canCancel(later(status: 'pending'), now), isTrue);
    for (final s in ['cancelled', 'completed', 'noShow']) {
      expect(BarberBookingViewModel.canCancel(later(status: s), now), isFalse);
    }
  });

  testWidgets('shows the barber when the salon has named barbers', (tester) async {
    await pumpDetails(tester, sita(), barberName: 'Ram');
    expect(find.text('BARBER'), findsOneWidget);
    expect(find.text('Ram'), findsOneWidget);
  });

  testWidgets('no barber row without named barbers', (tester) async {
    await pumpDetails(tester, sita());
    expect(find.text('BARBER'), findsNothing);
  });
}
