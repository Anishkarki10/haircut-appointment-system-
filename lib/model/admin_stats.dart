// Used by Admin · Overview.
// Stores dashboard totals, daily counts and items needing attention.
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

// Things on the platform an admin may need to act on (US #79).
// Pending salon registrations come from the review list itself.
class AdminAttention {
  const AdminAttention({
    required this.pausedShops,
    required this.cancelledToday,
  });

  // Published salons that stopped taking new bookings.
  final int pausedShops;
  // Bookings cancelled or missed today, across every salon.
  final int cancelledToday;

  static const none = AdminAttention(pausedShops: 0, cancelledToday: 0);
}

// Bookings on one day, for the weekly chart.
class AdminDayCount {
  const AdminDayCount({required this.date, required this.count});

  final DateTime date;
  final int count;

  static const _names = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
  String get weekdayName => _names[date.weekday - 1];

  // M T W T F S S
  String get label => const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][date.weekday - 1];
}
