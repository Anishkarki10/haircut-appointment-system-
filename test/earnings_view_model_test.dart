// US99: the salon's earnings for today, this week and this month.
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/model/barber_booking_model.dart';
import 'package:haircut_appointment_booking_system/model/earnings_summary.dart';
import 'package:haircut_appointment_booking_system/viewmodel/earnings_view_model.dart';

import 'barber_booking_view_model_test.dart' show FakeBookingRepo, booking;

// Remembers every list of dates it was asked for.
class _CountingRepo extends FakeBookingRepo {
  final asked = <List<String>>[];
  bool fail = false;
  @override
  Future<List<BarberBookingModel>> getBookingsForDates(String barberId, List<String> dates) {
    if (fail) throw Exception('unavailable');
    asked.add(dates);
    return super.getBookingsForDates(barberId, dates);
  }
}

void main() {
  late _CountingRepo repo;

  setUp(() {
    repo = _CountingRepo()
      ..saved = [
        booking('today', '2026-12-31', 600, status: 'completed'), // Rs. 500 each
        booking('today-later', '2026-12-31', 900), // still to come
        booking('sunday', '2026-12-27', 600, status: 'completed'),
        booking('saturday', '2026-12-26', 600, status: 'completed'), // last week
        booking('first', '2026-12-01', 600, status: 'completed'),
        booking('november', '2026-11-30', 600, status: 'completed'), // last month
      ];
  });

  test('today, this week and this month add up the right days', () async {
    final vm = EarningsViewModel(bookingRepo: repo, today: () => DateTime.utc(2026, 12, 31));
    expect(await vm.load('s1'), isTrue);
    expect(vm.summary(EarningsPeriod.today).earned, 500);
    expect(vm.summary(EarningsPeriod.today).upcoming, 1);
    expect(vm.summary(EarningsPeriod.week).earned, 1000); // Sunday 27th and today
    expect(vm.summary(EarningsPeriod.month).earned, 2000); // 1st, 26th, 27th, today
  });

  test('a 31-day month is asked for in two parts', () async {
    final vm = EarningsViewModel(bookingRepo: repo, today: () => DateTime.utc(2026, 12, 31));
    await vm.load('s1');
    expect(repo.asked.map((d) => d.length), [30, 1]);
    expect(repo.asked.first.first, '2026-12-01');
    expect(repo.asked.last.last, '2026-12-31');
  });

  test('early in a month the week reaches back into the month before', () async {
    final vm = EarningsViewModel(bookingRepo: repo, today: () => DateTime.utc(2026, 12, 2));
    await vm.load('s1');
    expect(repo.asked.expand((d) => d).first, '2026-11-29'); // that Sunday
    expect(vm.summary(EarningsPeriod.week).earned, 1000); // 30 Nov and 1 Dec
    expect(vm.summary(EarningsPeriod.month).earned, 500); // only 1 Dec
  });

  test('picking a period and a failed load', () async {
    final vm = EarningsViewModel(bookingRepo: repo, today: () => DateTime.utc(2026, 12, 31));
    vm.setPeriod(EarningsPeriod.month);
    expect(vm.period, EarningsPeriod.month);

    repo.fail = true;
    expect(await vm.load('s1'), isFalse);
    expect(vm.error, contains('unavailable'));
    expect(vm.loaded, isFalse);
  });
}
