import '../model/admin_stats.dart';

/// Admin panel: read-only figures across every salon.
abstract class AdminRepo {
  // Total bookings, published shops and customer accounts.
  Future<AdminStats> getStats();

  // Number of bookings on each date ('yyyy-MM-dd'), in the same order.
  Future<List<int>> bookingsPerDay(List<String> dates);
}
