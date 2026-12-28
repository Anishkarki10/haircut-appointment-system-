// US99: earnings are worked out from completed bookings only.
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/model/earnings_summary.dart';

import 'barber_booking_view_model_test.dart' show booking;

void main() {
  test('only completed bookings are earned; no-shows and upcoming are kept apart', () {
    final b = [
      booking('a', '2026-12-28', 600, status: 'completed'), // Rs. 500 each
      booking('b', '2026-12-28', 660, status: 'completed', walkIn: true),
      booking('c', '2026-12-28', 720, status: 'noShow'),
      booking('d', '2026-12-28', 780, status: 'cancelled'),
      booking('e', '2026-12-28', 840),
      booking('f', '2026-12-28', 900, status: 'pending'),
    ];
    final s = EarningsSummary.from(b);
    expect(s.earned, 1000);
    expect(s.visits, 2);
    expect(s.average, 500);
    expect(s.walkIns, 1);
    expect(s.walkInEarned, 500);
    expect(s.appEarned, 500);
    expect(s.noShows, 1);
    expect(s.noShowLost, 500);
    expect(s.upcoming, 2);
    expect(s.upcomingValue, 1000);
  });

  test('nothing booked is all zero', () {
    final s = EarningsSummary.from([]);
    expect(s.earned, 0);
    expect(s.average, 0);
  });

  test('weeks start on Sunday and months on the 1st', () {
    final monday = DateTime.utc(2026, 12, 28);
    expect(periodStart(EarningsPeriod.today, monday), monday);
    expect(periodStart(EarningsPeriod.week, monday), DateTime.utc(2026, 12, 27));
    expect(periodStart(EarningsPeriod.week, DateTime.utc(2026, 12, 27)), DateTime.utc(2026, 12, 27)); // a Sunday
    expect(periodStart(EarningsPeriod.week, DateTime.utc(2026, 12, 26)), DateTime.utc(2026, 12, 20)); // a Saturday
    expect(periodStart(EarningsPeriod.month, monday), DateTime.utc(2026, 12, 1));
    // A week can start in the month before.
    expect(periodStart(EarningsPeriod.week, DateTime.utc(2027, 1, 1)), DateTime.utc(2026, 12, 27));
  });
}
