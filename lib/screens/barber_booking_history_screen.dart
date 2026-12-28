// US98: the salon's past bookings, grouped by day, with filters by outcome.
// Opened from Profile. Tapping a booking shows its details (read only).
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/barber_theme.dart';
import '../constants/shared/service_catalog.dart';
import '../model/barber_booking_model.dart';
import '../model/barber_schedule_model.dart';
import '../model/shared/booking_slot.dart';
import '../repo/barber_booking_repo.dart';
import '../repo/barber_booking_repo_impl.dart';
import '../utils/barber_date_format.dart';
import '../viewmodel/booking_history_view_model.dart';
import '../widgets/barber_badge.dart';
import '../widgets/barber_button.dart';
import '../widgets/barber_top_bar.dart';
import '../widgets/shared/app_message.dart';
import 'barber_appointment_details_screen.dart';
import 'barber_booking_status.dart' show bookingTime, statusLabel, statusTone;

class BarberBookingHistoryScreen extends StatefulWidget {
  const BarberBookingHistoryScreen({super.key, required this.barberId, this.repo, this.today});

  final String barberId;
  final BarberBookingRepo? repo; // tests pass their own
  final DateTime Function()? today; // tests fix the date

  @override
  State<BarberBookingHistoryScreen> createState() => _BarberBookingHistoryScreenState();
}

class _BarberBookingHistoryScreenState extends State<BarberBookingHistoryScreen> {
  late final history = BookingHistoryViewModel(
    bookingRepo: widget.repo ?? BarberBookingRepoImpl(),
    today: widget.today,
  );

  @override
  void initState() {
    super.initState();
    history.load(widget.barberId);
  }

  @override
  void dispose() {
    history.dispose();
    super.dispose();
  }

  static const _filterNames = {
    'all': 'All',
    'completed': 'Completed',
    'noShow': 'No-show',
    'cancelled': 'Cancelled',
  };

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: history,
      child: Scaffold(
        backgroundColor: BarberColors.paper,
        body: SafeArea(
          child: Builder(builder: (context) => _body(context.watch<BookingHistoryViewModel>())),
        ),
      ),
    );
  }

  Widget _body(BookingHistoryViewModel vm) {
    final list = vm.bookings;
    final firstLoad = vm.loading && vm.daysLoaded == 0;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
      children: [
        const BarberTopBar(title: 'Booking history'),
        const SizedBox(height: 8),
        Text('PAST BOOKINGS',
            style: barberText(11, weight: FontWeight.w600, color: BarberColors.green, spacing: 1.2)),
        const SizedBox(height: 6),
        Text(vm.daysLoaded <= BookingHistoryViewModel.pageDays ? 'The last 30 days' : 'The last ${vm.daysLoaded} days',
            style: barberText(22, weight: FontWeight.w700, spacing: -0.4)),
        const SizedBox(height: 6),
        Text('Every finished, missed and cancelled booking, newest first.',
            style: barberText(13.5, color: BarberColors.muted, height: 1.45)),
        const SizedBox(height: 16),
        if (firstLoad)
          const Padding(
            padding: EdgeInsets.only(top: 40),
            child: Center(child: CircularProgressIndicator(color: BarberColors.green)),
          )
        else ...[
          _summary(vm),
          const SizedBox(height: 14),
          _filters(vm),
          const SizedBox(height: 6),
          if (vm.error != null) _errorBox(vm),
          if (list.isEmpty && vm.error == null) _empty(vm),
          ..._days(list),
          if (vm.hasOlder && vm.error == null) ...[
            const SizedBox(height: 12),
            BarberButton(
              label: vm.loading ? 'Loading...' : 'Show older bookings',
              icon: Icons.history,
              variant: BarberButtonVariant.secondary,
              expand: true,
              onPressed: vm.loading ? null : () => vm.loadOlder(widget.barberId),
            ),
          ] else if (!vm.hasOlder) ...[
            const SizedBox(height: 14),
            Center(
              child: Text('That is everything from the last year.',
                  style: barberText(12.5, color: BarberColors.muted)),
            ),
          ],
        ],
      ],
    );
  }

  // Three numbers for the days loaded so far.
  Widget _summary(BookingHistoryViewModel vm) {
    Widget stat(String label, int value, Color color) => Expanded(
          child: Column(
            children: [
              Text('$value', style: barberText(22, weight: FontWeight.w700, color: color)),
              const SizedBox(height: 2),
              Text(label, style: barberText(12, color: BarberColors.muted)),
            ],
          ),
        );
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: BarberColors.line),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Row(
            children: [
              stat('Completed', vm.count('completed'), BarberColors.green),
              stat('No-shows', vm.count('noShow'), BarberColors.ink),
              stat('Cancelled', vm.count('cancelled'), BarberColors.red),
            ],
          ),
          if (vm.notMarked > 0) ...[
            const SizedBox(height: 12),
            Text(
              vm.notMarked == 1
                  ? '1 booking was never marked done or no-show.'
                  : '${vm.notMarked} bookings were never marked done or no-show.',
              textAlign: TextAlign.center,
              style: barberText(12, color: const Color(0xFF7C4D11)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _filters(BookingHistoryViewModel vm) {
    // Wraps onto a second line on narrow phones, so every filter stays visible.
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final key in BookingHistoryViewModel.filters)
          ChoiceChip(
            label: Text('${_filterNames[key]} ${vm.count(key)}'),
            selected: vm.filter == key,
            showCheckmark: false,
            selectedColor: BarberColors.green,
            backgroundColor: BarberColors.soft,
            side: BorderSide.none,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            labelStyle: barberText(13,
                weight: FontWeight.w600, color: vm.filter == key ? Colors.white : BarberColors.ink),
            visualDensity: VisualDensity.compact,
            onSelected: (_) => vm.setFilter(key),
          ),
      ],
    );
  }

  Widget _empty(BookingHistoryViewModel vm) {
    final text = vm.filter == 'all'
        ? 'No past bookings in these days yet.'
        : 'No ${_filterNames[vm.filter]!.toLowerCase()} bookings in these days.';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Column(
        children: [
          const Icon(Icons.event_note_outlined, size: 34, color: BarberColors.muted),
          const SizedBox(height: 8),
          Text(text, textAlign: TextAlign.center, style: barberText(13.5, color: BarberColors.muted)),
        ],
      ),
    );
  }

  Widget _errorBox(BookingHistoryViewModel vm) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: BarberColors.cream, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          const Icon(Icons.wifi_off, size: 18, color: BarberColors.amber),
          const SizedBox(width: 10),
          Expanded(child: Text(AppMessage.friendlyError(vm.error), style: barberText(12.5, height: 1.4))),
          TextButton(
            onPressed: vm.loading
                ? null
                : () => vm.daysLoaded == 0 ? vm.load(widget.barberId) : vm.loadOlder(widget.barberId),
            child: Text('Try again', style: barberText(13, weight: FontWeight.w600, color: BarberColors.green)),
          ),
        ],
      ),
    );
  }

  // "Today", "Yesterday" or "Monday, 21 December".
  String _dayTitle(String date) {
    final today = (widget.today ?? nepalToday)();
    if (date == BarberScheduleModel.dateKey(today)) return 'Today';
    if (date == BarberScheduleModel.dateKey(today.subtract(const Duration(days: 1)))) return 'Yesterday';
    final d = DateTime.tryParse(date);
    return d == null ? date : formatLongDate(d);
  }

  // One card per day, newest day first.
  List<Widget> _days(List<BarberBookingModel> list) {
    final days = <String, List<BarberBookingModel>>{};
    for (final b in list) {
      days.putIfAbsent(b.date, () => []).add(b);
    }
    return [
      for (final entry in days.entries) ...[
        Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 8),
          child: Row(
            children: [
              Expanded(child: Text(_dayTitle(entry.key), style: barberText(14, weight: FontWeight.w700))),
              Text(entry.value.length == 1 ? '1 booking' : '${entry.value.length} bookings',
                  style: barberText(12, color: BarberColors.muted)),
            ],
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: BarberColors.line),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              for (var i = 0; i < entry.value.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: BarberColors.line, indent: 14, endIndent: 14),
                _row(entry.value[i]),
              ],
            ],
          ),
        ),
      ],
    ];
  }

  Widget _row(BarberBookingModel b) {
    final notMarked = b.status == 'pending' || b.status == 'confirmed';
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => BarberAppointmentDetailsScreen(booking: b, canUpdate: false),
      )),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
        child: Row(
          children: [
            SizedBox(width: 50, child: Text(bookingTime(b), style: barberText(14, weight: FontWeight.w600))),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(b.customerName,
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: barberText(14, weight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text('${b.walkIn ? 'Walk-in · ' : ''}${b.service} · ${formatRupees(b.price)}',
                      maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: barberText(12, color: BarberColors.muted, height: 1.3)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            notMarked
                ? const BarberBadge('Not marked', tone: BarberTone.amber)
                : BarberBadge(statusLabel(b.status), tone: statusTone(b.status)),
          ],
        ),
      ),
    );
  }
}
