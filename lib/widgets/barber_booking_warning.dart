// Asks before a schedule change that affects bookings customers already have.
// Used by the Hours tab when blocking a day or changing a day's hours.
import 'package:flutter/material.dart';

import '../constants/barber_theme.dart';
import '../model/barber_booking_model.dart';
import '../model/barber_schedule_model.dart';
import 'barber_button.dart';

// Bookings that no longer fit [hours] (null means the day is closed).
List<BarberBookingModel> bookingsOutsideHours(List<BarberBookingModel> bookings, DayHours? hours) => [
      for (final b in bookings)
        if (hours == null || b.startMinute < hours.open || b.startMinute + b.durationMinutes > hours.close) b,
    ];

// True when the owner wants to go ahead. [bookings] is null when they could
// not be checked; an empty list goes ahead without asking.
Future<bool> confirmAffectedBookings(
  BuildContext context, {
  required List<BarberBookingModel>? bookings,
  required String confirmLabel,
  String? message, // what happens to them, if not the usual schedule note
}) async {
  if (bookings != null && bookings.isEmpty) return true;
  final answer = await showDialog<bool>(
    context: context,
    builder: (context) => BarberBookingWarning(bookings: bookings, confirmLabel: confirmLabel, message: message),
  );
  return answer == true;
}

class BarberBookingWarning extends StatelessWidget {
  const BarberBookingWarning({super.key, required this.bookings, required this.confirmLabel, this.message});

  final List<BarberBookingModel>? bookings;
  final String confirmLabel;
  final String? message;

  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  // "Sat 26 Dec · 10:00"
  String _when(BarberBookingModel b) {
    final d = DateTime.tryParse(b.date);
    final time = '${(b.startMinute ~/ 60).toString().padLeft(2, '0')}:${(b.startMinute % 60).toString().padLeft(2, '0')}';
    if (d == null) return '${b.date} · $time';
    return '${_days[d.weekday - 1]} ${d.day} ${_months[d.month - 1]} · $time';
  }

  @override
  Widget build(BuildContext context) {
    final list = bookings;
    final title = list == null
        ? "Couldn't check bookings"
        : list.length == 1
            ? '1 customer is booked'
            : '${list.length} customers are booked';
    final message = list == null
        ? "We couldn't check if customers are booked then. Any bookings stay confirmed."
        : this.message ?? "Their bookings stay confirmed, so you'll need to tell them or keep the time free for them.";

    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(color: BarberColors.cream, shape: BoxShape.circle),
                  child: const Icon(Icons.warning_amber_rounded, color: BarberColors.amber, size: 26),
                ),
              ),
              const SizedBox(height: 14),
              Semantics(
                header: true,
                child: Text(title, textAlign: TextAlign.center, style: barberText(18, weight: FontWeight.w700)),
              ),
              const SizedBox(height: 6),
              Text(message,
                  textAlign: TextAlign.center, style: barberText(13.5, color: BarberColors.muted, height: 1.4)),
              if (list != null) ...[
                const SizedBox(height: 16),
                // The affected bookings, in a card like the rows on the Today tab.
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                  decoration: BoxDecoration(
                    color: BarberColors.paper,
                    border: Border.all(color: BarberColors.line),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      for (final (i, b) in list.take(5).indexed) ...[
                        if (i > 0) const Divider(height: 1, color: BarberColors.line),
                        _bookingRow(b),
                      ],
                      if (list.length > 5) ...[
                        const Divider(height: 1, color: BarberColors.line),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Text('and ${list.length - 5} more', style: barberText(12.5, color: BarberColors.muted)),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              BarberButton(
                label: confirmLabel,
                expand: true,
                onPressed: () => Navigator.pop(context, true),
              ),
              const SizedBox(height: 8),
              BarberButton(
                label: 'Go back',
                variant: BarberButtonVariant.secondary,
                expand: true,
                onPressed: () => Navigator.pop(context, false),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // One booking: when it is, then who and what.
  Widget _bookingRow(BarberBookingModel b) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(color: BarberColors.mint, borderRadius: BorderRadius.circular(11)),
            child: const Icon(Icons.event_outlined, size: 17, color: BarberColors.green),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_when(b), style: barberText(13.5, weight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text('${b.customerName} · ${b.service}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: barberText(12.5, color: BarberColors.muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
