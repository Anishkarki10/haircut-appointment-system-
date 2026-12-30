// Used by Admin · No Shows.
// Groups missed appointments by customer.
import 'admin_booking.dart';

// US38: one customer's missed bookings, for the admin's No-shows list.
class AdminNoShowCustomer {
  const AdminNoShowCustomer({
    required this.customerId,
    required this.name,
    required this.phone,
    required this.missed,
  });

  final String customerId;
  final String name;
  final String phone;
  final List<AdminBooking> missed; // latest first

  // Missed two or more: worth a closer look.
  bool get repeat => missed.length >= 2;
}

// Groups no-show bookings by customer: most missed first, then the most
// recent. Walk-ins are left out, they have no customer account.
List<AdminNoShowCustomer> groupNoShows(List<AdminBooking> bookings) {
  final byCustomer = <String, List<AdminBooking>>{};
  for (final b in bookings) {
    if (b.walkIn || b.status != 'noShow' || b.customerId.isEmpty) continue;
    byCustomer.putIfAbsent(b.customerId, () => []).add(b);
  }
  final customers = [
    for (final entry in byCustomer.entries)
      AdminNoShowCustomer(
        customerId: entry.key,
        name: entry.value.first.customerName,
        phone: entry.value.first.customerPhone,
        missed: entry.value..sort((a, b) => b.date.compareTo(a.date)),
      ),
  ];
  customers.sort((a, b) {
    final byCount = b.missed.length.compareTo(a.missed.length);
    return byCount != 0 ? byCount : b.missed.first.date.compareTo(a.missed.first.date);
  });
  return customers;
}
