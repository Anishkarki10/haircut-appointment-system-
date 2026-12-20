// Platform-wide figures shown on the admin overview (US #42).
class AdminStats {
  const AdminStats({
    required this.totalBookings,
    required this.registeredShops,
    required this.registeredUsers,
  });

  final int totalBookings;
  // Salons with a published listing on the customer map.
  final int registeredShops;
  // Customer accounts.
  final int registeredUsers;

  static const empty = AdminStats(totalBookings: 0, registeredShops: 0, registeredUsers: 0);
}

// Bookings on one day, for the weekly chart.
class AdminDayCount {
  const AdminDayCount({required this.date, required this.count});

  final DateTime date;
  final int count;

  // M T W T F S S
  String get label => const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][date.weekday - 1];
}
