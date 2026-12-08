import 'package:flutter/material.dart';

import '../constants/barber_theme.dart';
import '../model/booking_model.dart';
import '../utils/barber_date_format.dart';
import 'barber_button.dart';
import 'barber_heading.dart';

Future<bool> showCompleteAppointmentSheet(BuildContext context, BookingModel booking) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x8F0E1511),
    builder: (ctx) => Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.fromLTRB(21, 25, 21, 18),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(23)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(color: BarberColors.mint, shape: BoxShape.circle),
              child: const Icon(Icons.check, color: BarberColors.green, size: 24),
            ),
          ),
          const SizedBox(height: 8),
          BarberHeading(
            center: true,
            title: 'Complete this appointment?',
            copy: '${booking.customerName} · ${booking.service}\n'
                '${formatHhMm(booking.startTime)}–${formatHhMm(booking.endTime)} · £${booking.price}',
          ),
          BarberButton(
            label: 'Mark as completed',
            icon: Icons.check,
            expand: true,
            onPressed: () => Navigator.pop(ctx, true),
          ),
          const SizedBox(height: 5),
          BarberButton(label: 'Not yet', variant: BarberButtonVariant.quiet, onPressed: () => Navigator.pop(ctx, false)),
        ],
      ),
    ),
  );
  return result ?? false;
}
