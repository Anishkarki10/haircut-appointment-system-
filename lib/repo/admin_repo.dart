// Used by Admin · Dashboard and Bookings.
// Lists the data requests available to the admin view models.
import '../model/admin_booking.dart';
import '../model/admin_problem_report.dart';
import '../model/admin_stats.dart';
import '../model/barber_schedule_model.dart';

/// Admin panel: read-only figures across every salon.
abstract class AdminRepo {
  // Total bookings, published shops and customer accounts.
  Future<AdminStats> getStats();

  // Number of bookings on each date ('yyyy-MM-dd'), in the same order.
  Future<List<int>> bookingsPerDay(List<String> dates);

  // Paused salons and today's cancelled or missed bookings.
  Future<AdminAttention> getAttention(String today);

  // Every salon's bookings on one date, earliest first.
  Future<List<AdminBooking>> bookingsOn(String date);

  // US #87: the newest bookings across every salon, by when they were made.
  // [before] continues from an older page.
  Future<List<AdminBooking>> recentBookings({DateTime? before, int limit = 30});

  // US #87: one booking by its full reference, or null when there is none.
  Future<AdminBooking?> findBooking(String id);

  // US106: every problem customers reported, newest first.
  Future<List<AdminProblemReport>> problemReports();

  // Who sent the reports, keyed by customer id. Deleted accounts are left out.
  Future<Map<String, AdminReportCustomer>> reportCustomers(Set<String> ids);

  // Marks a report as sorted, or opens it again.
  Future<void> setReportSorted(AdminProblemReport report, bool sorted);

  // US38: bookings marked as no-shows on these dates (at most 30).
  Future<List<AdminBooking>> noShowsOn(List<String> dates);

  // US #44: confirmed or pending bookings on these dates, every salon.
  Future<List<AdminBooking>> activeBookingsOn(List<String> dates);

  // Current hours, days off and barbers of these salons, keyed by barberId.
  // A salon that never saved a schedule is left out.
  Future<Map<String, BarberScheduleModel>> schedulesFor(Set<String> barberIds);

  // US #85: cancel an upcoming booking with a reason the customer and salon
  // see. [keepBlocks] are blocks other active bookings on the same chair
  // still hold (an overlap), so they stay taken.
  Future<void> cancelBooking(AdminBooking booking, String reason, {Set<int> keepBlocks = const {}});
}
