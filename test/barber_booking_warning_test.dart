import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/model/barber_booking_model.dart';
import 'package:haircut_appointment_booking_system/model/barber_schedule_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/barber_booking_view_model.dart';
import 'package:haircut_appointment_booking_system/widgets/barber_booking_warning.dart';

import 'barber_booking_view_model_test.dart' show FakeBookingRepo, booking;

// Shows the warning from a button and records the owner's answer.
Future<List<bool>> pumpWarning(WidgetTester tester, List<BarberBookingModel>? bookings) async {
  final answers = <bool>[];
  await tester.pumpWidget(MaterialApp(
    home: Builder(
      builder: (context) => TextButton(
        child: const Text('save'),
        onPressed: () async => answers.add(await confirmAffectedBookings(context,
            bookings: bookings, confirmLabel: 'Block anyway')),
      ),
    ),
  ));
  await tester.tap(find.text('save'));
  await tester.pumpAndSettle();
  return answers;
}

void main() {
  test('bookings outside the new hours, or all of them when closed', () {
    final list = [
      booking('early', '2026-12-26', 8 * 60),
      booking('fits', '2026-12-26', 10 * 60),
      booking('late', '2026-12-26', 17 * 60 + 45), // runs past 18:00
    ];
    expect(bookingsOutsideHours(list, const DayHours(9 * 60, 18 * 60)).map((b) => b.id), ['early', 'late']);
    expect(bookingsOutsideHours(list, const DayHours(8 * 60, 19 * 60)), isEmpty);
    expect(bookingsOutsideHours(list, null), hasLength(3));
  });

  test('only confirmed and pending bookings count; a failed read gives null', () async {
    final repo = FakeBookingRepo()..saved = [
      booking('a', '2026-12-26', 600),
      booking('b', '2026-12-26', 660, status: 'pending'),
      booking('c', '2026-12-26', 720, status: 'cancelled'),
      booking('d', '2026-12-26', 780, status: 'completed'),
      booking('e', '2026-12-27', 600),
    ];
    final vm = BarberBookingViewModel(bookingRepo: repo);
    expect((await vm.activeBookingsOn('s1', ['2026-12-26']))!.map((b) => b.id), ['a', 'b']);
    expect(await vm.activeBookingsOn('s1', []), isEmpty);
    expect(await BarberBookingViewModel(bookingRepo: _BrokenRepo()).activeBookingsOn('s1', ['2026-12-26']), isNull);
  });

  testWidgets('no bookings: goes ahead without asking', (tester) async {
    final answers = await pumpWarning(tester, []);
    expect(answers, [true]);
    expect(find.byType(BarberBookingWarning), findsNothing);
  });

  testWidgets('lists the booked customers and lets the owner choose', (tester) async {
    final answers = await pumpWarning(tester, [booking('Sita', '2026-12-26', 600), booking('Hari', '2026-12-26', 660)]);
    expect(find.text('2 customers are booked'), findsOneWidget);
    expect(find.text('Sat 26 Dec · 10:00'), findsOneWidget);
    expect(find.text('Customer Hari · Haircut'), findsOneWidget);
    await tester.tap(find.text('Go back'));
    await tester.pumpAndSettle();
    expect(answers, [false]);

    await tester.tap(find.text('save'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Block anyway'));
    await tester.pumpAndSettle();
    expect(answers, [false, true]);
  });

  testWidgets('many bookings show five and a count', (tester) async {
    await pumpWarning(tester, [for (var i = 0; i < 8; i++) booking('c$i', '2026-12-26', 540 + i * 30)]);
    expect(find.text('and 3 more'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('if bookings could not be checked, it says so', (tester) async {
    await pumpWarning(tester, null);
    expect(find.text("Couldn't check bookings"), findsOneWidget);
  });
}

class _BrokenRepo extends FakeBookingRepo {
  @override
  Future<List<BarberBookingModel>> getBookingsForDates(String barberId, List<String> dates) async => throw Exception('offline');
}
