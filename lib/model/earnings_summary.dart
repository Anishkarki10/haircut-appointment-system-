// Used by Barber · Earnings.
// Groups earnings for the selected period.
// US99: what the salon earned in a period, from its bookings.
// Only completed bookings count as earned.
import 'barber_booking_model.dart';

class EarningsSummary {
  final int earned; // Rs. from completed bookings
  final int visits; // completed bookings
  final int walkIns; // completed walk-ins
  final int walkInEarned;
  final int noShows;
  final int noShowLost; // Rs. the no-shows would have paid
  final int upcoming; // still booked (pending or confirmed)
  final int upcomingValue;

  const EarningsSummary({
    this.earned = 0,
    this.visits = 0,
    this.walkIns = 0,
    this.walkInEarned = 0,
    this.noShows = 0,
    this.noShowLost = 0,
    this.upcoming = 0,
    this.upcomingValue = 0,
  });

  // Average per completed visit, or 0 with no visits.
  int get average => visits == 0 ? 0 : (earned / visits).round();

  int get appEarned => earned - walkInEarned;

  factory EarningsSummary.from(Iterable<BarberBookingModel> bookings) {
    var earned = 0, visits = 0, walkIns = 0, walkInEarned = 0;
    var noShows = 0, noShowLost = 0, upcoming = 0, upcomingValue = 0;
    for (final b in bookings) {
      if (b.status == 'completed') {
        earned += b.price;
        visits++;
        if (b.walkIn) {
          walkIns++;
          walkInEarned += b.price;
        }
      } else if (b.status == 'noShow') {
        noShows++;
        noShowLost += b.price;
      } else if (b.status == 'pending' || b.status == 'confirmed') {
        upcoming++;
        upcomingValue += b.price;
      }
    }
    return EarningsSummary(
      earned: earned,
      visits: visits,
      walkIns: walkIns,
      walkInEarned: walkInEarned,
      noShows: noShows,
      noShowLost: noShowLost,
      upcoming: upcoming,
      upcomingValue: upcomingValue,
    );
  }
}

// The periods the salon can pick, all in Nepal dates.
enum EarningsPeriod { today, week, month }

// The first day of [period] that contains [today].
// Weeks start on Sunday, as they do in Nepal.
DateTime periodStart(EarningsPeriod period, DateTime today) {
  final day = DateTime.utc(today.year, today.month, today.day);
  switch (period) {
    case EarningsPeriod.today:
      return day;
    case EarningsPeriod.week:
      return day.subtract(Duration(days: day.weekday % 7)); // Sunday is weekday 7
    case EarningsPeriod.month:
      return DateTime.utc(day.year, day.month, 1);
  }
}
