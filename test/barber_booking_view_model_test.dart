import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/model/barber_booking_model.dart';
import 'package:haircut_appointment_booking_system/repo/barber_booking_repo.dart';
import 'package:haircut_appointment_booking_system/viewmodel/barber_booking_view_model.dart';

BarberBookingModel booking(String id, String date, int start,
    {String status = 'confirmed', String customerId = 'c1', bool walkIn = false}) {
  return BarberBookingModel(
    id: id, barberId: 's1', customerId: customerId, customerName: 'Customer $id', walkIn: walkIn, service: 'Haircut',
    price: 500, date: date, startMinute: start, durationMinutes: 30, status: status,
  );
}

class FakeBookingRepo implements BarberBookingRepo {
  List<BarberBookingModel> saved = [];
  List<String> askedDates = [];

  @override
  Future<List<BarberBookingModel>> getBookingsByDate(String barberId, String date) async {
    return saved.where((b) => b.date == date).toList();
  }

  @override
  Future<List<BarberBookingModel>> getBookingsForDates(String barberId, List<String> dates) async {
    askedDates = dates;
    return saved.where((b) => dates.contains(b.date)).toList();
  }

  // US37: remembers the last salon cancellation; [failCancel] makes it fail.
  bool failCancel = false;
  String? cancelledReason;
  @override
  Future<void> cancelBooking(BarberBookingModel booking, String reason) async {
    if (failCancel) throw Exception('permission-denied');
    cancelledReason = reason;
  }

  // Tests push bookings into [live] to act like Firestore updates.
  final live = StreamController<List<BarberBookingModel>>.broadcast();
  @override
  Stream<List<BarberBookingModel>> watchBookingsForDates(String barberId, List<String> dates) => live.stream;

  @override
  Future<List<BarberBookingModel>> getCustomerVisits(String barberId, String customerId) async {
    if (failVisits) throw Exception('unavailable');
    return saved.where((b) => b.customerId == customerId).toList();
  }
  bool failVisits = false;

  @override
  Future<void> updateStatus(BarberBookingModel booking, String status) async {}

  // The barber's chair the last walk-in asked for (null = any).
  int? walkInChair;

  // Walk-ins the screen asked for, saved straight into [saved].
  @override
  Future<BarberBookingModel> addWalkIn({
    required String barberId,
    required DateTime date,
    required int startMinute,
    required List<String> serviceIds,
    String name = '',
    String phone = '',
    int? chair,
  }) async {
    final b = BarberBookingModel(
      id: 'walk${saved.length}', barberId: barberId,
      customerName: name.trim().isEmpty ? 'Walk-in' : name.trim(),
      service: serviceIds.join(', '), price: 500, durationMinutes: 30,
      date: '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
      startMinute: startMinute, status: 'confirmed', walkIn: true, chair: chair ?? 0,
    );
    walkInChair = chair;
    saved = [...saved, b];
    return b;
  }
}

// The time was taken by someone else just before saving.
class FailingWalkInRepo extends FakeBookingRepo {
  @override
  Future<BarberBookingModel> addWalkIn({
    required String barberId,
    required DateTime date,
    required int startMinute,
    required List<String> serviceIds,
    String name = '',
    String phone = '',
    int? chair,
  }) async {
    throw StateError('That time is no longer free. Pick another time.');
  }
}

void main() {
  const dates = ['2026-12-19', '2026-12-20', '2026-12-21', '2026-12-22'];

  test('lists only dates with bookings, with counts, cancelled left out', () async {
    final repo = FakeBookingRepo()
      ..saved = [
        booking('a', '2026-12-21', 600),
        booking('b', '2026-12-19', 540),
        booking('c', '2026-12-21', 660),
        booking('d', '2026-12-20', 600, status: 'cancelled'),
      ];
    final vm = BarberBookingViewModel(bookingRepo: repo);
    await vm.loadUpcoming('s1', dates);

    expect(repo.askedDates, dates);
    expect(vm.bookedDates, {'2026-12-19': 1, '2026-12-21': 2});
    expect(vm.bookedDates.keys.toList(), ['2026-12-19', '2026-12-21']);
  });

  test('starts on today and shows only that day', () async {
    final repo = FakeBookingRepo()
      ..saved = [booking('a', '2026-12-19', 540), booking('b', '2026-12-21', 600)];
    final vm = BarberBookingViewModel(bookingRepo: repo);
    await vm.loadUpcoming('s1', dates);

    expect(vm.selectedDate, '2026-12-19');
    expect(vm.bookings.map((b) => b.id), ['a']);
  });

  test('picking a date shows that day and survives a refresh', () async {
    final repo = FakeBookingRepo()
      ..saved = [booking('a', '2026-12-19', 540), booking('b', '2026-12-21', 600)];
    final vm = BarberBookingViewModel(bookingRepo: repo);
    await vm.loadUpcoming('s1', dates);

    vm.selectDate('2026-12-21');
    expect(vm.bookings.map((b) => b.id), ['b']);

    await vm.loadUpcoming('s1', dates);
    expect(vm.selectedDate, '2026-12-21');
  });

  test('goes back to today when the chosen day has no bookings left', () async {
    final repo = FakeBookingRepo()
      ..saved = [booking('a', '2026-12-19', 540), booking('b', '2026-12-21', 600)];
    final vm = BarberBookingViewModel(bookingRepo: repo);
    await vm.loadUpcoming('s1', dates);
    vm.selectDate('2026-12-21');

    repo.saved = [booking('a', '2026-12-19', 540), booking('b', '2026-12-21', 600, status: 'cancelled')];
    await vm.loadUpcoming('s1', dates);
    expect(vm.selectedDate, '2026-12-19');
  });

  test('a walk-in is added to the chosen day straight away', () async {
    final repo = FakeBookingRepo()..saved = [booking('a', '2026-12-19', 600)];
    final vm = BarberBookingViewModel(bookingRepo: repo);
    await vm.loadUpcoming('s1', dates);

    final ok = await vm.addWalkIn(barberId: 's1', date: DateTime(2026, 12, 19),
        startMinute: 540, serviceIds: ['haircut']);

    expect(ok, isTrue);
    expect(vm.addingWalkIn, isFalse);
    // Sorted by time: the 09:00 walk-in comes before the 10:00 booking.
    expect(vm.bookings.map((b) => b.customerName), ['Walk-in', 'Customer a']);
    expect(vm.bookings.first.walkIn, isTrue);
    expect(vm.bookedDates, {'2026-12-19': 2});
  });

  test('a walk-in on a new day adds that day to the booked dates', () async {
    final repo = FakeBookingRepo()..saved = [booking('a', '2026-12-19', 600)];
    final vm = BarberBookingViewModel(bookingRepo: repo);
    await vm.loadUpcoming('s1', dates);

    await vm.addWalkIn(barberId: 's1', date: DateTime(2026, 12, 22),
        startMinute: 600, serviceIds: ['haircut'], name: '  Hari  ');

    expect(vm.bookedDates.keys, ['2026-12-19', '2026-12-22']);
    vm.selectDate('2026-12-22');
    expect(vm.bookings.single.customerName, 'Hari');
  });

  test('a failed walk-in keeps the list and stores the error', () async {
    final repo = FailingWalkInRepo()..saved = [booking('a', '2026-12-19', 600)];
    final vm = BarberBookingViewModel(bookingRepo: repo);
    await vm.loadUpcoming('s1', dates);

    final ok = await vm.addWalkIn(barberId: 's1', date: DateTime(2026, 12, 19),
        startMinute: 600, serviceIds: ['haircut']);

    expect(ok, isFalse);
    expect(vm.walkInError, contains('no longer free'));
    expect(vm.bookings.length, 1);
    expect(vm.addingWalkIn, isFalse);
  });

  test('clear forgets bookings and the chosen day', () async {
    final repo = FakeBookingRepo()..saved = [booking('a', '2026-12-19', 540)];
    final vm = BarberBookingViewModel(bookingRepo: repo);
    await vm.loadUpcoming('s1', dates);
    vm.clear();

    expect(vm.selectedDate, '');
    expect(vm.bookings, isEmpty);
    expect(vm.bookedDates, isEmpty);
  });

  test('past visits: only this customer\'s earlier, not cancelled bookings', () async {
    final now = booking('now', '2026-12-20', 600);
    final repo = FakeBookingRepo()..saved = [
      booking('old', '2026-11-02', 600),
      booking('sameDayEarlier', '2026-12-20', 540),
      booking('cancelled', '2026-11-10', 600, status: 'cancelled'),
      booking('later', '2026-12-28', 600),
      booking('other', '2026-11-01', 600, customerId: 'c2'),
      now,
    ];
    final vm = BarberBookingViewModel(bookingRepo: repo);
    await vm.loadVisits(now);
    expect(vm.pastVisits(now).map((b) => b.id).toSet(), {'old', 'sameDayEarlier'});
    expect(vm.loadingVisits, isFalse);
  });

  test('walk-ins have no history and failures are kept as an error', () async {
    final repo = FakeBookingRepo()..saved = [booking('w0', '2026-11-02', 600, customerId: 's1', walkIn: true)];
    final vm = BarberBookingViewModel(bookingRepo: repo);
    final walkIn = booking('w1', '2026-12-20', 600, customerId: 's1', walkIn: true);
    await vm.loadVisits(walkIn);
    expect(vm.pastVisits(walkIn), isEmpty);

    repo.failVisits = true;
    final customer = booking('c', '2026-12-20', 600);
    await vm.loadVisits(customer);
    expect(vm.visitsError, contains('unavailable'));
    expect(vm.loadingVisits, isFalse);
  });

  test('phone and notes are read from the booking', () {
    final b = BarberBookingModel.fromMap('x', {'barberId': 's1', 'customerId': 'c1',
      'customerPhone': '+9779800000000', 'notes': 'Short on the sides'});
    expect([b.customerId, b.customerPhone, b.notes], ['c1', '+9779800000000', 'Short on the sides']);
    final old = BarberBookingModel.fromMap('y', {});
    expect([old.customerPhone, old.notes], ['', '']);
  });
}
