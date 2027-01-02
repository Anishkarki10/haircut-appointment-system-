// Used by Admin · Bookings and Booking details.
// US #87: the booking's status with its own icon and colour, so it reads
// without relying on colour alone.
import 'package:flutter/material.dart';

import '../constants/admin_colors.dart';
import '../model/admin_booking.dart';

class AdminBookingStatusChip extends StatelessWidget {
  const AdminBookingStatusChip({super.key, required this.booking});

  final AdminBooking booking;

  static Color colorOf(String status) => switch (status) {
        'cancelled' || 'noShow' => AdminColors.danger,
        'pending' => AdminColors.warning,
        'completed' => AdminColors.green,
        _ => AdminColors.primary,
      };

  static IconData iconOf(String status) => switch (status) {
        'cancelled' => Icons.cancel_outlined,
        'noShow' => Icons.person_off_outlined,
        'pending' => Icons.hourglass_empty,
        'completed' => Icons.done_all,
        _ => Icons.event_available_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final color = colorOf(booking.status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(iconOf(booking.status), size: 13, color: color),
          const SizedBox(width: 4),
          Text(booking.statusLabel,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
        ],
      ),
    );
  }
}
