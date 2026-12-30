// Used by Admin · Conflicts.
// Describes bookings that need a schedule check.
import 'admin_booking.dart';

// Why a booking can't go ahead as booked (US #44).
enum ConflictKind {
  // Two active bookings share time on the same chair.
  overlap,
  // The salon now closes on that weekday.
  closedDay,
  // The salon blocked that date as a day off.
  dayOff,
  // The booking starts before opening or ends after closing.
  outsideHours,
  // No barber works the booked chair that day.
  noBarber,
}

// One problem the admin should resolve, with the bookings it involves.
class BookingConflict {
  const BookingConflict({
    required this.kind,
    required this.bookings,
  });

  final ConflictKind kind;
  // Earliest first. An overlap has two or more, a schedule clash one.
  final List<AdminBooking> bookings;

  AdminBooking get first => bookings.first;
  String get barberId => first.barberId;
  String get shopName => first.shopName;
  String get date => first.date;

  // Same conflict, same key, so a resolved one can be dropped from the list.
  String get key => '${kind.name}:${[for (final b in bookings) b.id].join(',')}';

  String get title => switch (kind) {
        ConflictKind.overlap => 'Overlapping bookings',
        ConflictKind.closedDay => 'Booked on a closed day',
        ConflictKind.dayOff => 'Booked on a day off',
        ConflictKind.outsideHours => 'Booked outside opening hours',
        ConflictKind.noBarber => 'No barber on this chair',
      };

  String get description => switch (kind) {
        ConflictKind.overlap =>
          '${bookings.length} bookings share the same chair at the same time.',
        ConflictKind.closedDay => 'The salon is now closed on this weekday.',
        ConflictKind.dayOff => 'The salon blocked this date after it was booked.',
        ConflictKind.outsideHours => 'The salon\'s hours changed after it was booked.',
        ConflictKind.noBarber => 'Fewer barbers work this day than when it was booked.',
      };
}
