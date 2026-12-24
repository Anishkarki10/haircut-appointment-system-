// US #44: find bookings that can't all go ahead as booked.
import '../model/admin_booking.dart';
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
