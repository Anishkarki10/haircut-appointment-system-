// US #44: find bookings that can't all go ahead as booked.
import '../model/admin_booking.dart';
import '../model/barber_schedule_model.dart';
import '../model/booking_conflict.dart';

// Active bookings that share time on the same salon chair and day. Bookings
// that touch end to end (10:00-10:30 and 10:30-11:00) don't overlap.
List<BookingConflict> findOverlaps(List<AdminBooking> bookings) {
  final chairs = <String, List<AdminBooking>>{};
  for (final b in bookings) {
    if (!b.isActive) continue;
    chairs.putIfAbsent('${b.barberId}|${b.date}|${b.chair}', () => []).add(b);
  }

  final conflicts = <BookingConflict>[];
  for (final day in chairs.values) {
    day.sort((a, b) => a.startMinute.compareTo(b.startMinute));
    var group = <AdminBooking>[];
    var groupEnd = -1;
    for (final b in day) {
      if (group.isNotEmpty && b.startMinute < groupEnd) {
        group.add(b);
        if (b.endMinute > groupEnd) groupEnd = b.endMinute;
        continue;
      }
      if (group.length > 1) {
        conflicts.add(BookingConflict(kind: ConflictKind.overlap, bookings: group));
      }
      group = [b];
      groupEnd = b.endMinute;
    }
    if (group.length > 1) {
      conflicts.add(BookingConflict(kind: ConflictKind.overlap, bookings: group));
    }
  }
  return conflicts;
}

// Active bookings the salon's current schedule no longer allows: the day
// is blocked or closed, the time is outside opening hours, or nobody works
// the booked chair. [schedules] is keyed by barberId; salons without one
// are skipped. One conflict per booking, the most serious reason first.
List<BookingConflict> findScheduleClashes(
    List<AdminBooking> bookings, Map<String, BarberScheduleModel> schedules) {
  final conflicts = <BookingConflict>[];
  for (final b in bookings) {
    final schedule = schedules[b.barberId];
    final day = DateTime.tryParse(b.date);
    if (!b.isActive || schedule == null || day == null) continue;
    final date = DateTime.utc(day.year, day.month, day.day);

    final hours = schedule.weeklyHours[BarberScheduleModel.keyForDate(date)];
    final ConflictKind? kind;
    if (schedule.isDayOff(date)) {
      kind = ConflictKind.dayOff;
    } else if (hours == null) {
      kind = ConflictKind.closedDay;
    } else if (b.startMinute < hours.open || b.endMinute > hours.close) {
      kind = ConflictKind.outsideHours;
    } else if (!schedule.chairsOn(date).contains(b.chair)) {
      kind = ConflictKind.noBarber;
    } else {
      kind = null;
    }
    if (kind != null) conflicts.add(BookingConflict(kind: kind, bookings: [b]));
  }
  return conflicts;
}

// Every conflict, soonest date first, overlaps before schedule clashes.
List<BookingConflict> findConflicts(
    List<AdminBooking> bookings, Map<String, BarberScheduleModel> schedules) {
  final all = [...findOverlaps(bookings), ...findScheduleClashes(bookings, schedules)];
  all.sort((a, b) {
    final byDate = a.date.compareTo(b.date);
    if (byDate != 0) return byDate;
    final byKind = a.kind.index.compareTo(b.kind.index);
    if (byKind != 0) return byKind;
    return a.first.startMinute.compareTo(b.first.startMinute);
  });
  return all;
}
