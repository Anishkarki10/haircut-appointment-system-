import 'package:flutter/material.dart';

import '../constants/barber_theme.dart';
import '../widgets/barber_badge.dart';
import '../widgets/barber_brand_header.dart';
import '../widgets/barber_button.dart';
import '../widgets/barber_heading.dart';
import '../widgets/barber_toast.dart';

import 'barber_view_appointment.dart';


class BarberBookingStatusScreen extends StatefulWidget {
  const BarberBookingStatusScreen({super.key});

  @override
  State<BarberBookingStatusScreen> createState() => _BarberBookingStatusScreenState();
}

enum BookingStatus { pending, confirmed, completed, noShow, cancelled }

extension on BookingStatus {
  String get label => switch (this) {
    BookingStatus.pending => 'Pending',
    BookingStatus.confirmed => 'Confirmed',
    BookingStatus.completed => 'Completed',
    BookingStatus.noShow => 'No-show',
    BookingStatus.cancelled => 'Cancelled',
  };
  BarberTone get tone => switch (this) {
    BookingStatus.pending => BarberTone.amber,
    BookingStatus.confirmed => BarberTone.green,
    BookingStatus.completed => BarberTone.green,
    BookingStatus.noShow => BarberTone.grey,
    BookingStatus.cancelled => BarberTone.red,
  };
}

class _Booking {
  _Booking(this.time, this.name, this.service, this.price, this.status);
  final String time;
  final String name;
  final String service;
  final int price;
  BookingStatus status;
}

class _BarberBookingStatusScreenState extends State<BarberBookingStatusScreen> {
  final List<_Booking> bookings = [
    _Booking('10:00', 'Noah Williams', 'Classic cut', 22, BookingStatus.confirmed),
    _Booking('11:30', 'Mason Reid', 'Skin fade', 26, BookingStatus.pending),
    _Booking('12:30', 'Ethan Cole', 'Skin fade', 26, BookingStatus.confirmed),
    _Booking('14:00', 'Sam Khan', 'Beard trim', 14, BookingStatus.confirmed),
    _Booking('15:00', 'Leo Brooks', 'Classic cut', 22, BookingStatus.pending),
    _Booking('16:15', 'Jamie Fox', 'Classic cut', 22, BookingStatus.confirmed),
  ];

  List<_Booking> get _requests => bookings.where((b) => b.status == BookingStatus.pending).toList();
  List<_Booking> get _today => bookings.where((b) => b.status != BookingStatus.pending).toList();

  void _setStatus(_Booking b, BookingStatus status) {
    final wasPending = b.status == BookingStatus.pending;
    setState(() => b.status = status);
    final verb = switch (status) {
      BookingStatus.confirmed => 'confirmed',
      BookingStatus.completed => 'marked completed',
      BookingStatus.noShow => 'marked as no-show',
      BookingStatus.cancelled => wasPending ? 'declined' : 'cancelled',
      BookingStatus.pending => 'set to pending',
    };
    showBarberToast(context, '${b.name} $verb');
  }

  Future<void> _openStatusSheet(_Booking b) async {
    final picked = await showModalBottomSheet<BookingStatus>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _StatusSheet(booking: b),
    );
    if (!mounted || picked == null || picked == b.status) return;
    _setStatus(b, picked);
  }

  /// US71 – open the appointment details; it can return a new status.
  Future<void> _openAppointment(_Booking b) async {
    final result = await Navigator.of(context).push<String>(MaterialPageRoute(
      builder: (_) => BarberViewAppointmentScreen(
        customerName: b.name,
        time: b.time,
        service: b.service,
        price: b.price,
        status: b.status.label,
      ),
    ));
    if (!mounted || result == null) return;
    final picked = BookingStatus.values.firstWhere((s) => s.label == result, orElse: () => b.status);
    if (picked != b.status) _setStatus(b, picked);
  }

  @override
  Widget build(BuildContext context) {
    final confirmed = bookings.where((b) => b.status == BookingStatus.confirmed || b.status == BookingStatus.completed);
    final value = confirmed.fold<int>(0, (sum, b) => sum + b.price);
    final first = confirmed.isEmpty ? '—' : confirmed.first.time;

    return Scaffold(
      backgroundColor: BarberColors.paper,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 40),
          children: [
            BarberBrandHeader(
              trailing: BarberIconButton(icon: Icons.notifications_none_rounded, tooltip: 'Alerts', onPressed: () {}),
            ),
            // Header (home-header)
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('FRIDAY, 14 JUNE', style: barberText(11, weight: FontWeight.w800, color: BarberColors.green, spacing: 1.6)),
                      const SizedBox(height: 7),
                      Text('Good morning, Ram.', style: barberText(25, weight: FontWeight.w800, spacing: -0.9, height: 1.2)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),

            // Day summary (green card)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 17, horizontal: 8),
              decoration: BoxDecoration(color: BarberColors.green, borderRadius: BorderRadius.circular(17)),
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    _summary('${confirmed.length}', 'confirmed'),
                    const VerticalDivider(color: Color(0x2EFFFFFF), width: 1),
                    _summary('£$value', 'booked value'),
                    const VerticalDivider(color: Color(0x2EFFFFFF), width: 1),
                    _summary(first, 'first client'),
                  ],
                ),
              ),
            ),

            // Needs your reply
            if (_requests.isNotEmpty) ...[
              BarberSectionRow('Needs your reply', trailing: BarberBadge('${_requests.length}', tone: BarberTone.amber)),
              for (final b in _requests)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFAF0),
                    border: Border.all(color: const Color(0xFFEAD9BC)),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Row(
                    children: [
                      Text(b.time, style: barberText(14, weight: FontWeight.w800)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(b.name, style: barberText(14, weight: FontWeight.w800)),
                            const SizedBox(height: 2),
                            Text('${b.service} · £${b.price}', style: barberText(12, color: BarberColors.muted)),
                          ],
                        ),
                      ),
                      BarberIconButton(
                        icon: Icons.close,
                        size: 38,
                        tooltip: 'Decline ${b.name}',
                        onPressed: () => _setStatus(b, BookingStatus.cancelled),
                      ),
                      const SizedBox(width: 6),
                      BarberIconButton(
                        icon: Icons.check,
                        size: 38,
                        filled: true,
                        tooltip: 'Confirm ${b.name}',
                        onPressed: () => _setStatus(b, BookingStatus.confirmed),
                      ),
                    ],
                  ),
                ),
            ],

            // Today timeline
            BarberSectionRow('Today', trailing: Text('In time order', style: barberText(12, color: BarberColors.muted))),
            for (final b in _today)
              InkWell(
                onTap: () => _openAppointment(b), // tap a booking → View appointment (US71)
                child: Container(
                  constraints: const BoxConstraints(minHeight: 66),
                  decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: BarberColors.line))),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 60,
                        child: Row(
                          children: [
                            Text(b.time, style: barberText(13, weight: FontWeight.w800)),
                            const SizedBox(width: 6),
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: b.status == BookingStatus.confirmed ? BarberColors.green : BarberColors.line,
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
                            Text(b.name, style: barberText(14, weight: FontWeight.w800)),
                            const SizedBox(height: 2),
                            Text(b.service, style: barberText(12, color: BarberColors.muted)),
                          ],
                        ),
                      ),
                      if (b.status != BookingStatus.confirmed) ...[
                        BarberBadge(b.status.label, tone: b.status.tone),
                        const SizedBox(width: 4),
                      ],
                      TextButton(
                        onPressed: () => _openStatusSheet(b),
                        child: Text(
                          b.status == BookingStatus.confirmed ? 'Update' : 'Change',
                          style: barberText(13, weight: FontWeight.w800, color: BarberColors.green),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _summary(String value, String label) => Expanded(
    child: Column(
      children: [
        Text(value, style: barberText(19, weight: FontWeight.w800, color: Colors.white)),
        const SizedBox(height: 2),
        Text(label, style: barberText(11, color: const Color(0xFFC6D9CE))),
      ],
    ),
  );
}

/// Modal (Figma `modal` style) to pick a new booking status.
class _StatusSheet extends StatelessWidget {
  const _StatusSheet({required this.booking});
  final _Booking booking;

  @override
  Widget build(BuildContext context) {
    Widget option(BookingStatus s, IconData icon, String text) {
      final selected = booking.status == s;
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: selected ? const Color(0xFFF3F8F5) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
            side: BorderSide(color: selected ? BarberColors.green : BarberColors.line, width: selected ? 2 : 1),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(13),
            onTap: () => Navigator.pop(context, s),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              child: Row(
                children: [
                  Icon(icon, size: 20, color: s == BookingStatus.cancelled ? BarberColors.red : BarberColors.green),
                  const SizedBox(width: 12),
                  Expanded(child: Text(text, style: barberText(14, weight: FontWeight.w800))),
                  if (selected) const Icon(Icons.check_circle, size: 18, color: BarberColors.green),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.fromLTRB(21, 25, 21, 18),
      decoration: BoxDecoration(color: BarberColors.paper, borderRadius: BorderRadius.circular(23)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(color: BarberColors.mint, shape: BoxShape.circle),
              child: const Icon(Icons.event_note_outlined, color: BarberColors.green, size: 23),
            ),
          ),
          const SizedBox(height: 8),
          BarberHeading(
            center: true,
            title: 'Update booking',
            copy: '${booking.time} · ${booking.name} · ${booking.service}',
          ),
          option(BookingStatus.confirmed, Icons.event_available_outlined, 'Confirmed'),
          option(BookingStatus.completed, Icons.check_circle_outline, 'Mark as completed'),
          option(BookingStatus.noShow, Icons.person_off_outlined, 'Mark as no-show'),
          option(BookingStatus.cancelled, Icons.cancel_outlined, 'Cancel booking'),
          BarberButton(label: 'Close', variant: BarberButtonVariant.quiet, onPressed: () => Navigator.pop(context)),
        ],
      ),
    );
  }
}
