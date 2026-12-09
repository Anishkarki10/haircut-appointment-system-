import 'package:flutter/material.dart';

import '../constants/barber_theme.dart';
import '../model/booking_model.dart';
import '../utils/barber_date_format.dart';
import 'barber_badge.dart';

class BarberAppointmentTile extends StatelessWidget {
  const BarberAppointmentTile({
    super.key,
    required this.booking,
    this.onTap,
    this.actionLabel = 'View',
    this.onAction,
    this.isCurrent = false,
    this.busy = false,
  });

  final BookingModel booking;

  final VoidCallback? onTap;
  final String actionLabel;

  final VoidCallback? onAction;

  final bool isCurrent;

  final bool busy;

  @override
  Widget build(BuildContext context) {
    final done = booking.status == BookingStatus.completed || booking.status == BookingStatus.noShow;

    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 66),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: BarberColors.line))),
        child: Row(
          children: [
            SizedBox(
              width: 60,
              child: Row(
                children: [
                  Text(formatHhMm(booking.startTime),
                      style: barberText(13, weight: FontWeight.w800, color: done ? BarberColors.muted : BarberColors.ink)),
                  const SizedBox(width: 6),
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: done ? BarberColors.line : BarberColors.green,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isCurrent) ...[
                    Text(
                      DateTime.now().isBefore(booking.startTime) ? 'NEXT' : 'NOW',
                      style: barberText(10, weight: FontWeight.w800, color: BarberColors.green, spacing: 1.4),
                    ),
                    const SizedBox(height: 2),
                  ],
                  Text(booking.customerName, style: barberText(14, weight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(booking.service, style: barberText(12, color: BarberColors.muted)),
                ],
              ),
            ),
            if (done) ...[
              BarberBadge(
                booking.status.label,
                tone: booking.status == BookingStatus.completed ? BarberTone.green : BarberTone.grey,
              ),
              const SizedBox(width: 4),
            ],
            if (busy)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 18),
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: BarberColors.green),
                ),
              )
            else
              TextButton(
                onPressed: onAction ?? onTap,
                child: Text(actionLabel, style: barberText(13, weight: FontWeight.w800, color: BarberColors.green)),
              ),
          ],
        ),
      ),
    );
  }
}
