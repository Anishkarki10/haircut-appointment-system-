import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../constants/barber_theme.dart';
import '../constants/shared/service_catalog.dart';
import '../model/barber_booking_model.dart';
import '../utils/barber_date_format.dart';
import '../viewmodel/barber_booking_view_model.dart';
import '../widgets/barber_badge.dart';
import '../widgets/barber_brand_header.dart';
import '../widgets/barber_button.dart';
import '../widgets/barber_cancel_sheet.dart';
import '../widgets/barber_heading.dart';
import '../widgets/barber_toast.dart';
import '../widgets/shared/app_message.dart';
import 'barber_booking_status.dart';

/// US71 – one booking as the salon sees it, opened from the Today tab.
/// Returns 'completed' or 'noShow' when the owner taps one of the buttons;
/// the Today tab saves it. Returns 'cancelled' after the salon cancels (US37).
class BarberAppointmentDetailsScreen extends StatefulWidget {
  const BarberAppointmentDetailsScreen({super.key, required this.booking, required this.canUpdate, this.barberName});

  final BarberBookingModel booking;
  // The named barber on the booking's chair, if the salon has named barbers.
  final String? barberName;
  // True once a confirmed booking has started.
  final bool canUpdate;

  @override
  State<BarberAppointmentDetailsScreen> createState() => _BarberAppointmentDetailsScreenState();
}

class _BarberAppointmentDetailsScreenState extends State<BarberAppointmentDetailsScreen> {
  BarberBookingModel get b => widget.booking;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<BarberBookingViewModel>().loadVisits(b);
    });
  }

  String _hhmm(int minutes) =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

  // "Wednesday, 23 December" from '2026-12-23'.
  String _dateLabel(String date) {
    final day = DateTime.tryParse(date);
    return day == null ? date : formatLongDate(day);
  }

  String _shortDate(String date) {
    final day = DateTime.tryParse(date);
    if (day == null) return date;
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${day.day} ${months[day.month - 1]} ${day.year}';
  }

  String get _initials {
    final words = b.customerName.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return '?';
    return words.take(2).map((w) => w.characters.first.toUpperCase()).join();
  }

  // Open the phone's dialler. If that fails, copy the number instead.
  Future<void> _call() async {
    final phone = b.customerPhone.replaceAll(' ', '');
    try {
      if (await launchUrl(Uri(scheme: 'tel', path: phone))) return;
    } catch (_) {
      // Fall back to copying below.
    }
    await Clipboard.setData(ClipboardData(text: b.customerPhone));
    if (mounted) showBarberToast(context, 'Number copied: ${b.customerPhone}');
  }

  // Current time in Nepal, as a plain date and time like the booking's.
  DateTime get _nowNpt {
    final t = DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 45));
    return DateTime(t.year, t.month, t.day, t.hour, t.minute);
  }

  // US37: ask for a reason, then cancel and go back to the Today tab.
  Future<void> _cancel() async {
    final reason = await BarberCancelSheet.show(context, customerName: b.customerName);
    if (reason == null || !mounted) return;
    final vm = context.read<BarberBookingViewModel>();
    final ok = await vm.cancelBooking(b.id, reason);
    if (!mounted) return;
    if (!ok) {
      AppMessage.show(context,
        title: 'Booking not cancelled',
        message: AppMessage.friendlyError(vm.statusError, fallback: 'Refresh your bookings and try again.'),
        type: MessageType.error,
      );
      return;
    }
    Navigator.pop(context, 'cancelled');
  }

  // Why the status buttons are not shown, or null when they are.
  String? get _statusNote {
    if (widget.canUpdate) return null;
    if (b.status != 'confirmed') return null;
    return 'You can mark this booking once it starts at ${_hhmm(b.startMinute)}.';
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BarberBookingViewModel>();
    final past = vm.pastVisits(b);
    final hasPhone = b.customerPhone.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: BarberColors.paper,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
                children: [
                  const BarberBrandHeader(),
                  SizedBox(
                    height: 48,
                    child: Row(
                      children: [
                        BarberIconButton(
                          icon: Icons.arrow_back,
                          tooltip: 'Go back',
                          onPressed: () => Navigator.maybePop(context),
                        ),
                        Expanded(
                          child: Text('Appointment',
                              textAlign: TextAlign.center, style: barberText(16, weight: FontWeight.w800)),
                        ),
                        // Keeps the title centred.
                        const SizedBox(width: 42),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  _customerCard(hasPhone),
                  const SizedBox(height: 16),
                  _details(),
                  if (b.status == 'cancelled') ...[
                    const BarberSectionRow('Cancellation'),
                    _cancellation(),
                  ],
                  if (b.notes.trim().isNotEmpty) ...[
                    const BarberSectionRow('Customer notes'),
                    _notes(),
                  ],
                  if (!b.walkIn) ...[
                    BarberSectionRow('Past visits',
                        trailing: past.isEmpty
                            ? null
                            : Text(_visitSummary(past), style: barberText(12, color: BarberColors.muted))),
                    _pastVisits(vm, past),
                  ],
                ],
              ),
            ),
            _actions(),
          ],
        ),
      ),
    );
  }

  Widget _customerCard(bool hasPhone) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: BarberColors.line),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: BarberColors.mint,
                child: Text(_initials, style: barberText(16, weight: FontWeight.w800, color: BarberColors.green)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(b.customerName, style: barberText(16, weight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    Text(hasPhone ? b.customerPhone : 'No phone number',
                        style: barberText(12.5, color: BarberColors.muted)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  BarberBadge(statusLabel(b.status), tone: statusTone(b.status)),
                  if (b.walkIn) ...[
                    const SizedBox(height: 5),
                    const BarberBadge('Walk-in', tone: BarberTone.grey),
                  ],
                ],
              ),
            ],
          ),
          if (hasPhone) ...[
            const SizedBox(height: 14),
            BarberButton(
              label: 'Call ${b.customerName.split(' ').first}',
              icon: Icons.phone_outlined,
              variant: BarberButtonVariant.secondary,
              small: true,
              expand: true,
              onPressed: _call,
            ),
          ],
        ],
      ),
    );
  }

  Widget _details() {
    final end = b.startMinute + b.durationMinutes;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: BarberColors.line),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          _row(Icons.calendar_month_outlined, 'DATE', _dateLabel(b.date)),
          _row(Icons.schedule, 'TIME', '${_hhmm(b.startMinute)} – ${_hhmm(end)}  ·  ${b.durationMinutes} min'),
          if (widget.barberName != null) _row(Icons.person_outline, 'BARBER', widget.barberName!),
          _row(Icons.content_cut, 'SERVICES', b.service.isEmpty ? 'Not saved' : b.service),
          _row(Icons.payments_outlined, 'PRICE', formatRupees(b.price), last: true),
        ],
      ),
    );
  }

  Widget _row(IconData icon, String label, String value, {bool last = false}) {
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: BarberColors.green),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: barberText(10, color: BarberColors.muted, spacing: 1)),
                const SizedBox(height: 2),
                Text(value, style: barberText(15, weight: FontWeight.w800, height: 1.3)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _notes() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: BarberColors.cream, borderRadius: BorderRadius.circular(15)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.sticky_note_2_outlined, size: 18, color: BarberColors.amber),
          const SizedBox(width: 10),
          Expanded(child: Text(b.notes.trim(), style: barberText(13.5, height: 1.5))),
        ],
      ),
    );
  }

  // "3 visits · Rs. 1,500 paid": only completed visits count as paid.
  String _visitSummary(List<BarberBookingModel> past) {
    final paid = past.where((v) => v.status == 'completed').fold(0, (int sum, v) => sum + v.price);
    final visits = past.length == 1 ? '1 visit' : '${past.length} visits';
    return paid == 0 ? visits : '$visits · ${formatRupees(paid)} paid';
  }

  Widget _pastVisits(BarberBookingViewModel vm, List<BarberBookingModel> past) {
    if (vm.loadingVisits) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text('Loading past visits...', style: barberText(13, color: BarberColors.muted)),
      );
    }
    if (vm.visitsError != null) {
      return Row(
        children: [
          Expanded(
            child: Text("Couldn't load past visits.", style: barberText(13, color: BarberColors.muted)),
          ),
          TextButton(
            onPressed: () => vm.loadVisits(b),
            child: Text('Retry', style: barberText(13, weight: FontWeight.w800, color: BarberColors.green)),
          ),
        ],
      );
    }
    if (past.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: BarberColors.mint, borderRadius: BorderRadius.circular(14)),
        child: Row(
          children: [
            const Icon(Icons.waving_hand_outlined, size: 18, color: BarberColors.green),
            const SizedBox(width: 10),
            Expanded(
              child: Text('First visit to your salon', style: barberText(13.5, weight: FontWeight.w700)),
            ),
          ],
        ),
      );
    }
    return Column(
      children: [for (final v in past.take(5)) _visitRow(v)],
    );
  }

  Widget _visitRow(BarberBookingModel v) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: BarberColors.line))),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(v.service, style: barberText(14, weight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(_shortDate(v.date), style: barberText(12, color: BarberColors.muted)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // A no-show or upcoming visit is worth knowing about; completed is the usual case.
          if (v.status != 'completed') ...[
            BarberBadge(statusLabel(v.status), tone: statusTone(v.status)),
            const SizedBox(width: 8),
          ],
          Text(formatRupees(v.price), style: barberText(14, weight: FontWeight.w800)),
        ],
      ),
    );
  }

  // Who cancelled, and the salon's or KapalTime's reason (US #85).
  Widget _cancellation() {
    final bySalon = b.cancelledBy == 'salon';
    final byAdmin = b.cancelledBy == 'admin';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF9E5E3),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.event_busy_outlined, size: 18, color: BarberColors.red),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    bySalon
                        ? 'You cancelled this booking'
                        : byAdmin
                            ? 'KapalTime cancelled this booking'
                            : 'The customer cancelled this booking',
                    style: barberText(13.5, weight: FontWeight.w800)),
                if ((bySalon || byAdmin) && b.cancelReason.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text('Reason: ${b.cancelReason}', style: barberText(13, color: BarberColors.muted, height: 1.4)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _actions() {
    final note = _statusNote;
    // Once the Today tab says it has started, it can only be marked.
    final cancellable = !widget.canUpdate && BarberBookingViewModel.canCancel(b, _nowNpt);
    if (!widget.canUpdate && note == null && !cancellable) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: BarberColors.line)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (note != null)
            Row(
              children: [
                const Icon(Icons.info_outline, size: 18, color: BarberColors.muted),
                const SizedBox(width: 10),
                Expanded(child: Text(note, style: barberText(13, color: BarberColors.muted, height: 1.35))),
              ],
            ),
          if (cancellable) ...[
            if (note != null) const SizedBox(height: 12),
            BarberButton(
              label: 'Cancel booking',
              icon: Icons.event_busy_outlined,
              variant: BarberButtonVariant.danger,
              small: true,
              expand: true,
              onPressed: _cancel,
            ),
          ],
          if (widget.canUpdate)
            Row(
              children: [
                Expanded(
                  child: BarberButton(
                    label: 'No-show',
                    icon: Icons.person_off_outlined,
                    variant: BarberButtonVariant.secondary,
                    expand: true,
                    onPressed: () => Navigator.pop(context, 'noShow'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: BarberButton(
                    label: 'Completed',
                    icon: Icons.check,
                    expand: true,
                    onPressed: () => Navigator.pop(context, 'completed'),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

