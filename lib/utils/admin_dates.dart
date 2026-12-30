// Used by Admin · Bookings, Booking details and Approvals.
// Dates and times as the admin reads them, always in Nepal time.
const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

DateTime _nepal(DateTime time) => time.toUtc().add(const Duration(hours: 5, minutes: 45));

// '2026-12-24' -> 'Thu 24 Dec 2026'
String adminDayLabel(String dateKey) {
  final d = DateTime.tryParse(dateKey);
  return d == null ? dateKey : '${_days[d.weekday - 1]} ${d.day} ${_months[d.month - 1]} ${d.year}';
}

// 24 Dec 2026
String adminDateLabel(DateTime time) {
  final t = _nepal(time);
  return '${t.day} ${_months[t.month - 1]} ${t.year}';
}

// 24 Dec 2026, 2:50 PM
String adminTimestampLabel(DateTime time) {
  final t = _nepal(time);
  final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '${adminDateLabel(time)}, $hour:${t.minute.toString().padLeft(2, '0')} ${t.hour < 12 ? 'AM' : 'PM'}';
}
