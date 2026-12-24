// Asks before a schedule change that affects bookings customers already have.
// Used by the Hours tab when blocking a day or changing a day's hours.
import 'package:flutter/material.dart';

import '../constants/barber_theme.dart';
import '../model/barber_booking_model.dart';
import '../model/barber_schedule_model.dart';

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

    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      icon: const Icon(Icons.warning_amber_rounded, color: BarberColors.amber, size: 30),
      title: Text(title, textAlign: TextAlign.center, style: barberText(18, weight: FontWeight.w800)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(message, style: barberText(13.5, color: BarberColors.muted, height: 1.4)),
            if (list != null) ...[
              const SizedBox(height: 12),
              for (final b in list.take(5))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: Icon(Icons.event_outlined, size: 16, color: BarberColors.green),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_when(b), style: barberText(13, weight: FontWeight.w800)),
                            Text('${b.customerName} · ${b.service}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: barberText(12.5, color: BarberColors.muted)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              if (list.length > 5)
                Text('and ${list.length - 5} more', style: barberText(12.5, color: BarberColors.muted)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text('Go back', style: barberText(14, weight: FontWeight.w700, color: BarberColors.muted)),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirmLabel, style: barberText(14, weight: FontWeight.w800, color: BarberColors.green)),
        ),
      ],
    );
  }
}
