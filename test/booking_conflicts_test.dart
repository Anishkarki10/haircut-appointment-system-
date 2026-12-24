import 'package:flutter_test/flutter_test.dart';

import 'package:haircut_appointment_booking_system/model/admin_booking.dart';
import 'package:haircut_appointment_booking_system/model/barber_schedule_model.dart';
import 'package:haircut_appointment_booking_system/model/booking_conflict.dart';
import 'package:haircut_appointment_booking_system/utils/booking_conflicts.dart';
import 'package:haircut_appointment_booking_system/viewmodel/admin_conflicts_view_model.dart';

import 'admin_dashboard_test.dart' show FakeAdminRepo;

// 2027-01-04 is a Monday.
const monday = '2027-01-04';

AdminBooking booking(
  String id,
  int start, {
  int minutes = 30,
  String barber = 'b1',
  String date = monday,
  int chair = 0,
  String status = 'confirmed',
}) =>
    AdminBooking(
      id: id,
      shopName: '$barber Salon',
      customerName: 'Customer $id',
      service: 'Haircut',
      price: 500,
      date: date,
      startMinute: start,
      status: status,
      barberId: barber,
      chair: chair,
      durationMinutes: minutes,
      blocks: [for (var m = start; m < start + minutes; m += 30) m ~/ 30],
    );

// Open 9:00 AM to 6:00 PM every day, one barber.
BarberScheduleModel schedule({
  String barber = 'b1',
  List<String> daysOff = const [],
  bool closedMonday = false,
  int team = 1,
}) =>
    BarberScheduleModel(
      barberId: barber,
      weeklyHours: {
        for (final day in BarberScheduleModel.weekdayKeys)
          day: closedMonday && day == 'mon' ? null : const DayHours(540, 1080),
      },
      daysOff: daysOff,
      teamSize: team,
    );

void main() {
  group('findOverlaps', () {
    test('two bookings sharing time on one chair overlap', () {
      final conflicts = findOverlaps([booking('a', 600, minutes: 60), booking('b', 630)]);
      expect(conflicts.length, 1);
      expect(conflicts.single.kind, ConflictKind.overlap);
      expect(conflicts.single.bookings.map((b) => b.id), ['a', 'b']);
    });

    test('back to back bookings do not overlap', () {
      expect(findOverlaps([booking('a', 600), booking('b', 630)]), isEmpty);
    });

    test('different chairs, salons or days never overlap', () {
      expect(
        findOverlaps([
          booking('a', 600),
          booking('b', 600, chair: 1),
          booking('c', 600, barber: 'b2'),
          booking('d', 600, date: '2027-01-05'),
        ]),
        isEmpty,
      );
    });

    test('cancelled and finished bookings are ignored', () {
      expect(
        findOverlaps([
          booking('a', 600),
          booking('b', 600, status: 'cancelled'),
          booking('c', 600, status: 'completed'),
          booking('d', 600, status: 'noShow'),
        ]),
        isEmpty,
      );
    });

    test('a chain of overlaps is one conflict', () {
      final conflicts = findOverlaps([
        booking('a', 600, minutes: 60),
        booking('b', 630, minutes: 60),
        booking('c', 680),
        booking('d', 800),
      ]);
      expect(conflicts.single.bookings.map((b) => b.id), ['a', 'b', 'c']);
    });
  });

  group('findScheduleClashes', () {
    test('a booking that fits the schedule is fine', () {
      expect(findScheduleClashes([booking('a', 600)], {'b1': schedule()}), isEmpty);
    });

    test('a blocked date is a day off', () {
      final clash = findScheduleClashes([booking('a', 600)], {'b1': schedule(daysOff: [monday])});
      expect(clash.single.kind, ConflictKind.dayOff);
    });

    test('a weekday the salon now closes on', () {
      final clash = findScheduleClashes([booking('a', 600)], {'b1': schedule(closedMonday: true)});
      expect(clash.single.kind, ConflictKind.closedDay);
    });

    test('starting before opening or ending after closing', () {
      final clash = findScheduleClashes(
        [booking('early', 510), booking('late', 1050, minutes: 60)],
        {'b1': schedule()},
      );
      expect(clash.map((c) => c.kind), [ConflictKind.outsideHours, ConflictKind.outsideHours]);
    });

    test('a chair nobody works that day', () {
      final clash = findScheduleClashes([booking('a', 600, chair: 1)], {'b1': schedule()});
      expect(clash.single.kind, ConflictKind.noBarber);
      expect(findScheduleClashes([booking('a', 600, chair: 1)], {'b1': schedule(team: 2)}), isEmpty);
    });

    test('salons without a saved schedule are skipped', () {
      expect(findScheduleClashes([booking('a', 1300)], {}), isEmpty);
    });
  });

  group('findConflicts', () {
    test('soonest date first, overlaps before schedule clashes', () {
      final conflicts = findConflicts([
        booking('late', 600, date: '2027-01-05', chair: 1),
        booking('a', 600),
        booking('b', 600),
        booking('c', 510),
      ], {'b1': schedule()});
      expect(conflicts.map((c) => c.kind), [
        ConflictKind.overlap,
        ConflictKind.outsideHours,
        ConflictKind.noBarber,
      ]);
      expect(conflicts.last.date, '2027-01-05');
    });
  });

  group('AdminConflictsViewModel', () {
    test('checks the next 30 days and lists the conflicts', () async {
      final repo = FakeAdminRepo()
        ..active = [booking('a', 600), booking('b', 600)]
        ..schedules = {'b1': schedule()};
      final vm = AdminConflictsViewModel(adminRepo: repo);
      expect(await vm.load(), isTrue);
      expect(repo.activeDates.length, 30);
      expect(vm.conflicts.length, 1);
      expect(vm.checkedAt, isNotNull);
    });

    test('resolving an overlap keeps the other booking\'s blocks', () async {
      final repo = FakeAdminRepo()
        ..active = [booking('a', 600, minutes: 60), booking('b', 630)]
        ..schedules = {'b1': schedule()};
      final vm = AdminConflictsViewModel(adminRepo: repo);
      await vm.load();
      final conflict = vm.conflicts.single;

      expect(await vm.resolve(conflict, conflict.bookings.first, 'Double booked'), isTrue);
      expect(repo.cancelled['a'], 'Double booked');
      expect(repo.kept['a'], {21});
      expect(vm.conflicts, isEmpty);
    });

    test('a failed cancel keeps the conflict', () async {
      final repo = FakeAdminRepo()
        ..active = [booking('a', 510)]
        ..schedules = {'b1': schedule()};
      final vm = AdminConflictsViewModel(adminRepo: repo);
      await vm.load();
      repo.fail = true;
      expect(await vm.resolve(vm.conflicts.single, vm.conflicts.single.first, 'Too early'), isFalse);
      expect(vm.conflicts.length, 1);
      expect(vm.error, contains('permission-denied'));
    });
  });
}
