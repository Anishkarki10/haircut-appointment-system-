// US99: the earnings screen.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/model/barber_booking_model.dart';
import 'package:haircut_appointment_booking_system/screens/barber_earnings_screen.dart';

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
  final monday = DateTime.utc(2026, 12, 28);

  Future<void> pumpEarnings(WidgetTester tester, FakeBookingRepo repo) async {
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: BarberEarningsScreen(barberId: 's1', repo: repo, today: () => monday),
    ));
    await tester.pumpAndSettle();
  }

  FakeBookingRepo sample() => FakeBookingRepo()
    ..saved = [
      booking('a', '2026-12-28', 600, status: 'completed'), // Rs. 500 each
      booking('b', '2026-12-28', 660, status: 'completed', walkIn: true),
      booking('c', '2026-12-28', 900), // still to come
      booking('d', '2026-12-27', 600, status: 'noShow'), // Sunday, this week
      booking('e', '2026-12-10', 600, status: 'completed'), // this month only
    ];

  testWidgets('today shows the earned total, the split and what is still to come', (tester) async {
    await pumpEarnings(tester, sample());
    expect(find.text('Monday, 28 December'), findsOneWidget);
    expect(find.text('Rs. 1,000'), findsOneWidget);
    expect(find.text('2 visits · about Rs. 500 each'), findsOneWidget);
    expect(find.text('From walk-ins'), findsOneWidget);
    expect(find.text('Still to come today (1)'), findsOneWidget);
    expect(find.text('Missed from no-shows (0)'), findsOneWidget);
  });

  testWidgets('this week starts on Sunday and this month on the 1st', (tester) async {
    await pumpEarnings(tester, sample());

    await tester.tap(find.text('This week'));
    await tester.pumpAndSettle();
    expect(find.text('27 Dec – 28 Dec'), findsOneWidget);
    expect(find.text('Rs. 1,000'), findsOneWidget);
    expect(find.text('Missed from no-shows (1)'), findsOneWidget);
    expect(find.text('Booked, not done yet (1)'), findsOneWidget);

    await tester.tap(find.text('This month'));
    await tester.pumpAndSettle();
    expect(find.text('December 2026'), findsOneWidget);
    expect(find.text('Rs. 1,500'), findsOneWidget);
    expect(find.text('3 visits · about Rs. 500 each'), findsOneWidget);
  });

  testWidgets('no visits yet says so', (tester) async {
    await pumpEarnings(tester, FakeBookingRepo());
    expect(find.text('No completed visits yet'), findsOneWidget);
    expect(find.text('Rs. 0'), findsWidgets);
  });

  testWidgets('a failed load can be tried again', (tester) async {
    final repo = _BrokenRepo()..saved = [booking('a', '2026-12-28', 600, status: 'completed')];
    await pumpEarnings(tester, repo);
    expect(find.text('Try again'), findsOneWidget);
    repo.broken = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('1 visit · about Rs. 500 each'), findsOneWidget);
  });
}
