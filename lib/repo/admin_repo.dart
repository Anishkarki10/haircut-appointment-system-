import '../model/admin_stats.dart';

/// Admin panel: read-only figures across every salon.
abstract class AdminRepo {
  // Total bookings, published shops and customer accounts.
  Future<AdminStats> getStats();
}
