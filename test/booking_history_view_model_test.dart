// US98: the salon looks back at its past bookings.
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/model/barber_booking_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/booking_history_view_model.dart';

import 'barber_booking_view_model_test.dart' show FakeBookingRepo, booking;

class _BrokenRepo extends FakeBookingRepo {
  @override
  Future<List<BarberBookingModel>> getBookingsForDates(String barberId, List<String> dates) async =>
      throw Exception('unavailable');
}

void main() {
  // A fixed "today" so the dates never depend on when the test runs.
  final today = DateTime.utc(2026, 12, 28);
  late FakeBookingRepo repo;
  late BookingHistoryViewModel vm;

  setUp(() {
    repo = FakeBookingRepo()
      ..saved = [
        booking('today-done', '2026-12-28', 600, status: 'completed'),
        booking('today-later', '2026-12-28', 900), // still to come: not history yet
        booking('yesterday', '2026-12-27', 660, status: 'completed'),
        booking('yesterday-early', '2026-12-27', 540, status: 'noShow'),
        booking('cancelled', '2026-12-20', 600, status: 'cancelled'),
        booking('never-marked', '2026-12-15', 600),
        booking('tomorrow', '2026-12-29', 600),
        booking('last-month', '2026-11-20', 600, status: 'completed'),
      ];
    vm = BookingHistoryViewModel(bookingRepo: repo, today: () => today);
  });

  test('the first month: newest first, only finished bookings from today', () async {
    expect(await vm.load('s1'), isTrue);
    expect(repo.askedDates, hasLength(30));
    expect(repo.askedDates.first, '2026-12-28');
    expect(repo.askedDates.last, '2026-11-29');
    expect(vm.bookings.map((b) => b.id),
        ['today-done', 'yesterday', 'yesterday-early', 'cancelled', 'never-marked']);
  });

  test('counts and filters', () async {
    await vm.load('s1');
    expect(vm.count('all'), 5);
    expect(vm.count('completed'), 2);
    expect(vm.count('noShow'), 1);
    expect(vm.count('cancelled'), 1);
    expect(vm.notMarked, 1);

    vm.setFilter('noShow');
    expect(vm.bookings.map((b) => b.id), ['yesterday-early']);
    vm.setFilter('all');
    expect(vm.bookings, hasLength(5));
  });

  test('show older loads the month before and keeps the order', () async {
    await vm.load('s1');
    expect(await vm.loadOlder('s1'), isTrue);
    expect(repo.askedDates.first, '2026-11-28');
    expect(vm.daysLoaded, 60);
    expect(vm.bookings.last.id, 'last-month');
  });

  test('stops after a year', () async {
    await vm.load('s1');
    while (vm.hasOlder) {
      await vm.loadOlder('s1');
    }
    expect(vm.daysLoaded, BookingHistoryViewModel.maxDays);
    expect(await vm.loadOlder('s1'), isFalse);
  });

  test('a failed load keeps the error and loads nothing', () async {
    final broken = BookingHistoryViewModel(bookingRepo: _BrokenRepo(), today: () => today);
    expect(await broken.load('s1'), isFalse);
    expect(broken.error, contains('unavailable'));
    expect(broken.daysLoaded, 0);
    expect(broken.loading, isFalse);
  });
}
