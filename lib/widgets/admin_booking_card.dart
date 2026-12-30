// Used by Admin · Bookings.
// US #87: one recent booking: its number, customer, salon and status.
import 'package:flutter/material.dart';

import '../constants/admin_colors.dart';
import '../model/admin_booking.dart';
import '../utils/admin_dates.dart';
import 'admin_booking_status.dart';

class AdminBookingCard extends StatelessWidget {
  const AdminBookingCard({super.key, required this.booking, this.onTap});

  final AdminBooking booking;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    const small = TextStyle(fontSize: 12, color: AdminColors.secondary);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AdminColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AdminColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(booking.number,
                          style: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w700, color: AdminColors.primary)),
                    ),
                    AdminBookingStatusChip(booking: booking),
                  ],
                ),
                const SizedBox(height: 8),
                Text(booking.walkIn ? '${booking.customerName} (walk-in)' : booking.customerName,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700, color: AdminColors.text)),
                const SizedBox(height: 3),
                Text(booking.shopName, style: const TextStyle(fontSize: 13, color: AdminColors.text)),
                const SizedBox(height: 6),
                Text('For ${adminDayLabel(booking.date)}, ${booking.startLabel}', style: small),
                if (booking.createdAt != null) ...[
                  const SizedBox(height: 2),
                  Text('Booked ${adminTimestampLabel(booking.createdAt!)}', style: small),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
