import 'package:flutter/material.dart';

import '../constants/barber_theme.dart';
import '../model/booking_model.dart';
import '../utils/barber_date_format.dart';
import 'barber_button.dart';


class BarberRequestCard extends StatelessWidget {
  const BarberRequestCard({
    super.key,
    required this.booking,
    required this.onConfirm,
    required this.onDecline,
    this.busy = false,
  });

  final BookingModel booking;
  final VoidCallback onConfirm;
  final VoidCallback onDecline;

  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFAF0),
        border: Border.all(color: const Color(0xFFEAD9BC)),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: [
          Text(formatHhMm(booking.startTime), style: barberText(14, weight: FontWeight.w800)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(booking.customerName, style: barberText(14, weight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text('${booking.service} · £${booking.price}', style: barberText(12, color: BarberColors.muted)),
              ],
            ),
          ),
          if (busy)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 14),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: BarberColors.green),
              ),
            )
          else ...[
            BarberIconButton(
              icon: Icons.close,
              size: 38,
              tooltip: 'Decline ${booking.customerName}',
              onPressed: onDecline,
            ),
            const SizedBox(width: 6),
            BarberIconButton(
              icon: Icons.check,
              size: 38,
              filled: true,
              tooltip: 'Confirm ${booking.customerName}',
              onPressed: onConfirm,
            ),
          ],
        ],
      ),
    );
  }
}
