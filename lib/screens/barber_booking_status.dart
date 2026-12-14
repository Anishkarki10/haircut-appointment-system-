import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/barber_theme.dart';
import '../model/barber_schedule_model.dart';
import '../repo/barber_bookings_repo.dart';
import '../utils/barber_date_format.dart';
import '../viewmodel/schedule_view_model.dart';
import '../viewmodel/user_view_model.dart';
import '../widgets/app_message.dart';
import '../widgets/barber_badge.dart';
import '../widgets/barber_brand_header.dart';
import '../widgets/barber_button.dart';
import '../widgets/barber_heading.dart';
import '../widgets/barber_toast.dart';

import 'barber_view_appointment.dart';


class BarberBookingStatusScreen extends StatefulWidget {
  const BarberBookingStatusScreen({super.key, this.bookingsRepo});

  /// Where today's bookings come from; Firestore when not given (tests pass a fake).
  final BarberBookingsRepo? bookingsRepo;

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
  _Booking(this.id, this.startMinute, this.durationMinutes, this.name, this.service, this.price, this.status);
  final String id;
  final int startMinute;
  final int durationMinutes;
  final String name;
  final String service;
  final int price;
  BookingStatus status;

  String get time =>
      '${(startMinute ~/ 60).toString().padLeft(2, '0')}:${(startMinute % 60).toString().padLeft(2, '0')}';

  /// A 45-minute booking from 13:00 also holds the 13:30 chair.
  bool covers(int slotStart) =>
      startMinute < slotStart + 30 && startMinute + ((durationMinutes + 29) ~/ 30) * 30 > slotStart;
}

BookingStatus _statusFrom(String s) => switch (s) {
      'pending' => BookingStatus.pending,
      'completed' => BookingStatus.completed,
      'noShow' => BookingStatus.noShow,
      'cancelled' => BookingStatus.cancelled,
      _ => BookingStatus.confirmed,
    };

class _BarberBookingStatusScreenState extends State<BarberBookingStatusScreen> {
  // Today's bookings, read live from Firestore `bookings`.
  List<_Booking> bookings = [];
  bool bookingsLoading = true;
  String? bookingsError;
  StreamSubscription<List<BarberDayBooking>>? _sub;

  // Status changes made here. Saving a status is not allowed by the booking
  // rules yet, so they last until the app restarts.
  final Map<String, BookingStatus> _localStatus = {};

  @override
  void initState() {
    super.initState();
    // Today's hours and barbers come from the saved schedule (Hours tab).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final vm = context.read<ScheduleViewModel>();
      final id = context.read<UserViewModel>().users?.id;
      if (!vm.loaded && !vm.loading && id != null) vm.loadSchedule(id);
      _watchBookings();
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  void _watchBookings() {
    final id = context.read<UserViewModel>().users?.id;
    if (id == null) {
      setState(() => bookingsLoading = false);
      return;
    }
    final now = _nowNpt;
    final dateKey = BarberScheduleModel.dateKey(DateTime(now.year, now.month, now.day));
    final repo = widget.bookingsRepo ?? BarberBookingsRepoImpl();
    _sub?.cancel();
    setState(() {
      bookingsLoading = true;
      bookingsError = null;
    });
    _sub = repo.watchDay(id, dateKey).listen(
      (list) {
        if (!mounted) return;
        setState(() {
          bookingsLoading = false;
          bookings = [
            for (final b in list)
              _Booking(b.id, b.startMinute, b.durationMinutes, b.customerName, b.service, b.price,
                  _localStatus[b.id] ?? _statusFrom(b.status)),
          ];
        });
      },
      onError: (Object e) {
        if (!mounted) return;
        setState(() {
          bookingsLoading = false;
          bookingsError = e.toString();
        });
      },
    );
  }

  List<_Booking> get _requests => bookings.where((b) => b.status == BookingStatus.pending).toList();

  void _setStatus(_Booking b, BookingStatus status) {
    final wasPending = b.status == BookingStatus.pending;
    setState(() {
      b.status = status;
      _localStatus[b.id] = status;
    });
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

  // Used until the saved schedule has loaded.
  static const _fallbackHours = DayHours(9 * 60, 18 * 60);
  static const _slotMinutes = 30;

  static const _shortDays = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
  static const _shortMonths = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];

  /// Current time in Nepal (UTC+5:45), whatever the phone's time zone is.
  DateTime get _nowNpt => DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 45));

  String _hhmm(int minutes) =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';


  @override
  Widget build(BuildContext context) {
    final booked = bookings.where((b) => b.status == BookingStatus.confirmed || b.status == BookingStatus.completed).toList()
      ..sort((a, b) => a.startMinute.compareTo(b.startMinute));
    final value = booked.fold<int>(0, (sum, b) => sum + b.price);
    final first = booked.isEmpty ? '–' : booked.first.time;
    // The next booking still to do gets "Complete"; the rest get "View".
    final current = booked.where((b) => b.status == BookingStatus.confirmed).firstOrNull;

    final now = _nowNpt;
    final nowMinutes = now.hour * 60 + now.minute;
    final user = context.watch<UserViewModel>().users;
    final firstName = (user?.firstName ?? '').trim();
    final greeting = firstName.isEmpty ? '${greetingFor(now)}.' : '${greetingFor(now)}, $firstName.';
    final dateLabel = '${_shortDays[now.weekday - 1]}, ${now.day} ${_shortMonths[now.month - 1]}';

    // Salon capacity for today (Nepal date): opening hours, barbers working,
    // and any staff change saved on the Hours tab.
    final schedule = context.watch<ScheduleViewModel>().schedule;
    final today = DateTime(now.year, now.month, now.day);
    final weekday = BarberScheduleModel.keyForDate(today);
    final hours = schedule == null ? _fallbackHours : schedule.hoursOn(today);
    final normal = schedule?.barbersOnWeekday(weekday) ?? 1;
    final barbers = schedule?.barbersOn(today) ?? 1;
    final change = schedule?.staffChanges
        .where((c) => c.date == BarberScheduleModel.dateKey(today))
        .firstOrNull;
    final breaks = schedule?.breaksOn(weekday) ?? const <ScheduleBreak>[];

    return Scaffold(
      backgroundColor: BarberColors.paper,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 40),
          children: [
            const BarberBrandHeader(),
            // Header (home-header)
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(dateLabel, style: barberText(11, weight: FontWeight.w800, color: BarberColors.green, spacing: 1.6)),
                      const SizedBox(height: 7),
                      Text(greeting, style: barberText(25, weight: FontWeight.w800, spacing: -0.9, height: 1.2)),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                BarberIconButton(
                  icon: Icons.notifications_none_rounded,
                  tooltip: 'Alerts',
                  onPressed: () => showBarberToast(context, 'No new alerts'),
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
                    _summary('${booked.length}', 'appointments'),
                    const VerticalDivider(color: Color(0x2EFFFFFF), width: 1),
                    _summary('Rs. $value', 'booked value'),
                    const VerticalDivider(color: Color(0x2EFFFFFF), width: 1),
                    if (hours == null || barbers == 0)
                      _summary('Closed', 'today')
                    else if (barbers < normal)
                      _summary('$barbers of $normal', 'barbers today')
                    else
                      _summary('$barbers', 'barber${barbers == 1 ? '' : 's'} today'),
                  ],
                ),
              ),
            ),

            // Needs your reply (only when there are pending requests)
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
                            Text('${b.service} · Rs. ${b.price}', style: barberText(12, color: BarberColors.muted)),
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

            // Reduced-staff day (Hours → Staff changes).
            if (change != null && hours != null && barbers > 0 && barbers < normal)
              _staffBanner(
                '${normal - barbers} barber${normal - barbers == 1 ? '' : 's'} off today'
                '${change.reason.isEmpty ? '' : ' (${change.reason})'} · $barbers of $normal working',
              ),

            // Today: every 30-minute slot of the working day, with capacity.
            BarberSectionRow('Today', trailing: Text('First: $first · NPT', style: barberText(12, color: BarberColors.muted))),
            if (bookingsLoading)
              const Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: LinearProgressIndicator(minHeight: 2, color: BarberColors.green, backgroundColor: BarberColors.soft),
              ),
            if (bookingsError != null)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.fromLTRB(13, 4, 4, 4),
                decoration: BoxDecoration(color: const Color(0xFFFBEDEC), borderRadius: BorderRadius.circular(12)),
                child: Row(
                  children: [
                    Expanded(
                      child: Text("Couldn't load today's bookings. ${AppMessage.friendlyError(bookingsError)}",
                          style: barberText(12.5, color: BarberColors.red, height: 1.3)),
                    ),
                    TextButton(
                      onPressed: _watchBookings,
                      child: Text('Try again', style: barberText(12.5, weight: FontWeight.w800, color: BarberColors.green)),
                    ),
                  ],
                ),
              ),
            if (hours == null || barbers == 0)
              _closedCard(change?.reason ?? '')
            else
              for (var start = hours.open; start + _slotMinutes <= hours.close; start += _slotMinutes)
                _slotRow(
                  start: start,
                  nowMinutes: nowMinutes,
                  capacity: barbers,
                  onBreak: breaks.any((b) => b.start < start + _slotMinutes && b.end > start),
                  // Count every booking holding a chair in this slot, but list
                  // each customer only in the slot where they start.
                  booked: booked.where((b) => b.covers(start)).length,
                  slotBookings: booked.where((b) => b.startMinute >= start && b.startMinute < start + _slotMinutes).toList(),
                  current: current,
                ),
          ],
        ),
      ),
    );
  }

  Widget _staffBanner(String text) {
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(color: BarberColors.cream, borderRadius: BorderRadius.circular(13)),
      child: Row(
        children: [
          const Icon(Icons.person_off_outlined, size: 18, color: BarberColors.amber),
          const SizedBox(width: 9),
          Expanded(child: Text(text, style: barberText(13, weight: FontWeight.w700, height: 1.3))),
        ],
      ),
    );
  }

  Widget _closedCard(String reason) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: BarberColors.line),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        children: [
          const Icon(Icons.storefront_outlined, color: BarberColors.muted),
          const SizedBox(height: 6),
          Text('Closed today${reason.isEmpty ? '' : ' · $reason'}', style: barberText(15, weight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text('Change this on the Hours tab.', style: barberText(12, color: BarberColors.muted)),
        ],
      ),
    );
  }

  /// One 30-minute slot: "2 of 4 booked" with a bar, then the customers
  /// booked in it. Up to [capacity] customers can share the slot.
  Widget _slotRow({
    required int start,
    required int nowMinutes,
    required int capacity,
    required bool onBreak,
    required int booked,
    required List<_Booking> slotBookings,
    _Booking? current,
  }) {
    final end = start + _slotMinutes;
    final isPast = end <= nowMinutes;
    final count = booked;
    final full = count >= capacity;
    final free = (capacity - count).clamp(0, capacity);
    final status = onBreak
        ? 'Break'
        : isPast
            ? (count == 0 ? 'Past' : '$count of $capacity booked')
            : full
                ? '$count of $capacity booked'
                : count == 0
                    ? '$free free'
                    : '$count of $capacity booked · $free free';

    return Opacity(
      opacity: isPast || onBreak ? 0.55 : 1,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: BarberColors.line))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 60,
                  child: Text(_hhmm(start), style: barberText(13, weight: FontWeight.w800)),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${_hhmm(start)} – ${_hhmm(end)}', style: barberText(14, weight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text(status, style: barberText(12, color: BarberColors.muted)),
                    ],
                  ),
                ),
                if (full && !onBreak) const BarberBadge('Full', tone: BarberTone.grey),
              ],
            ),
            if (!onBreak && capacity > 1) ...[
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.only(left: 60),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: (count / capacity).clamp(0.0, 1.0),
                    minHeight: 5,
                    backgroundColor: BarberColors.soft,
                    color: full ? BarberColors.ink : BarberColors.green,
                    semanticsLabel: '$count of $capacity booked',
                  ),
                ),
              ),
            ],
            for (final b in slotBookings) _bookingLine(b, current),
          ],
        ),
      ),
    );
  }

  // A customer booked in a slot, with Complete (next to do) or View.
  Widget _bookingLine(_Booking b, _Booking? current) {
    final isCurrent = identical(b, current);
    return InkWell(
      onTap: () => _openAppointment(b),
      child: Padding(
        padding: const EdgeInsets.only(left: 60, top: 6),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(b.name, style: barberText(14, weight: FontWeight.w800)),
                  Text(b.service, style: barberText(12, color: BarberColors.muted)),
                ],
              ),
            ),
            if (b.status != BookingStatus.confirmed) ...[
              BarberBadge(b.status.label, tone: b.status.tone),
              const SizedBox(width: 4),
            ],
            // Long-press keeps the full status options.
            TextButton(
              onLongPress: () => _openStatusSheet(b),
              onPressed: isCurrent ? () => _setStatus(b, BookingStatus.completed) : () => _openAppointment(b),
              child: Text(
                isCurrent ? 'Complete' : 'View',
                style: barberText(13, weight: FontWeight.w800, color: BarberColors.green),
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
