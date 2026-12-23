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
    double width = 360}) async {
  tester.view.physicalSize = Size(width, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = FakeBookingRepo()
    ..saved = [...history, b]
    ..failVisits = failVisits;
  final results = <String?>[];
  await tester.pumpWidget(ChangeNotifierProvider(
    create: (_) => BarberBookingViewModel(bookingRepo: repo),
    child: MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          child: const Text('open'),
          onPressed: () async => results.add(await Navigator.of(context).push<String>(MaterialPageRoute(
            builder: (_) => BarberAppointmentDetailsScreen(booking: b, canUpdate: canUpdate),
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
}
