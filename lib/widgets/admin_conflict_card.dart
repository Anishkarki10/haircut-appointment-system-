// US #44: one booking conflict, with each booking involved and a button to
// resolve it by cancelling that booking (US #85).
import 'package:flutter/material.dart';

import '../constants/admin_colors.dart';
import '../model/admin_booking.dart';
import '../model/booking_conflict.dart';

class AdminConflictCard extends StatelessWidget {
  const AdminConflictCard({
    super.key,
    required this.conflict,
    required this.onCancel,
    this.isBusy,
    this.onOpen,
  });

  final BookingConflict conflict;
  final ValueChanged<AdminBooking> onCancel;
  final bool Function(String bookingId)? isBusy;
  final ValueChanged<AdminBooking>? onOpen; // US #87: its details

  IconData get icon => switch (conflict.kind) {
        ConflictKind.overlap => Icons.layers_outlined,
        ConflictKind.closedDay || ConflictKind.dayOff => Icons.event_busy_outlined,
        ConflictKind.outsideHours => Icons.schedule_outlined,
        ConflictKind.noBarber => Icons.person_off_outlined,
      };

  Widget bookingRow(AdminBooking booking) {
    final busy = isBusy?.call(booking.id) ?? false;
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
      decoration: BoxDecoration(
        color: AdminColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: onOpen == null ? null : () => onOpen!(booking),
              child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(booking.timeRange,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w700, color: AdminColors.text)),
                const SizedBox(height: 3),
                Text(
                  '${booking.walkIn ? 'Walk-in' : booking.customerName} · ${booking.service}',
                  style: const TextStyle(fontSize: 12, color: AdminColors.secondary),
                ),
                const SizedBox(height: 2),
                Text('${booking.number} · Chair ${booking.chair + 1} · ${booking.statusLabel}',
                    style: const TextStyle(fontSize: 11, color: AdminColors.secondary)),
              ],
            ),
            ),
          ),
          if (busy)
            const Padding(
              padding: EdgeInsets.all(12),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2, color: AdminColors.danger),
              ),
            )
          else
            TextButton(
              onPressed: () => onCancel(booking),
              style: TextButton.styleFrom(foregroundColor: AdminColors.danger),
              child: const Text('Cancel'),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AdminColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AdminColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AdminColors.dangerBackground,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 20, color: AdminColors.danger),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(conflict.title,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w700, color: AdminColors.text)),
                    const SizedBox(height: 2),
                    Text(conflict.shopName,
                        style: const TextStyle(fontSize: 12, color: AdminColors.secondary)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(conflict.description,
              style: const TextStyle(fontSize: 12, color: AdminColors.text)),
          for (final booking in conflict.bookings) bookingRow(booking),
        ],
      ),
    );
  }
}
