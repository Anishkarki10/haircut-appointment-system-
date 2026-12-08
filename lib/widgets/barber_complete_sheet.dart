import 'package:flutter/material.dart';

import '../constants/barber_theme.dart';
import '../model/booking_model.dart';
import '../utils/barber_date_format.dart';
import 'barber_button.dart';
import 'barber_heading.dart';

Future<BookingStatus?> showCompleteAppointmentSheet(
    BuildContext context,
    BookingModel booking, {
      bool allowNoShow = false,
    }) {
  return showModalBottomSheet<BookingStatus>(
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
            onPressed: () => Navigator.pop(ctx, BookingStatus.completed),
          ),
          // US38 – record a no-show instead.
          if (allowNoShow) ...[
            const SizedBox(height: 8),
            BarberButton(
              label: "Customer didn't show up",
              icon: Icons.person_off_outlined,
              variant: BarberButtonVariant.secondary,
              expand: true,
              onPressed: () => Navigator.pop(ctx, BookingStatus.noShow),
            ),
          ],
          const SizedBox(height: 5),
          BarberButton(label: 'Not yet', variant: BarberButtonVariant.quiet, onPressed: () => Navigator.pop(ctx)),
        ],
      ),
    ),
  );
}


Future<bool> confirmNoShow(BuildContext context, BookingModel booking) async {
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
              decoration: const BoxDecoration(color: Color(0xFFF9E5E3), shape: BoxShape.circle),
              child: const Icon(Icons.person_off_outlined, color: BarberColors.red, size: 23),
            ),
          ),
          const SizedBox(height: 8),
          BarberHeading(
            center: true,
            title: 'Mark as no-show?',
            copy: "${booking.customerName} didn't arrive for their ${formatHhMm(booking.startTime)} "
                "${booking.service.toLowerCase()}. This can't be changed later.",
          ),
          BarberButton(
            label: 'Yes, mark no-show',
            variant: BarberButtonVariant.danger,
            expand: true,
            onPressed: () => Navigator.pop(ctx, true),
          ),
          const SizedBox(height: 5),
          BarberButton(label: 'Go back', variant: BarberButtonVariant.quiet, onPressed: () => Navigator.pop(ctx, false)),
        ],
      ),
    ),
  );
  return result ?? false;
}
