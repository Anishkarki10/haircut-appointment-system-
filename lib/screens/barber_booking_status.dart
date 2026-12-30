import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/barber_theme.dart';
import '../constants/service_catalog.dart';
import '../model/barber_booking_model.dart';
import '../model/barber_schedule_model.dart';
import '../model/booking_slot.dart';
import '../utils/barber_date_format.dart';
import '../viewmodel/barber_alerts_view_model.dart';
import '../viewmodel/barber_booking_view_model.dart';
import '../viewmodel/schedule_view_model.dart';
import '../viewmodel/user_view_model.dart';
import '../widgets/shared/app_message.dart';
import '../widgets/barber_badge.dart';
import '../widgets/barber_alerts_bell.dart';
import '../widgets/barber_button.dart';
import '../widgets/barber_heading.dart';
import '../widgets/barber_toast.dart';
import '../widgets/barber_walk_in_sheet.dart';

import 'barber_appointment_details_screen.dart';
import 'barber_booking_alerts_screen.dart';


class BarberBookingStatusScreen extends StatefulWidget {
  const BarberBookingStatusScreen({super.key});

  @override
  State<BarberBookingStatusScreen> createState() => _BarberBookingStatusScreenState();
}

// Text shown for each booking status saved in Firestore.
String statusLabel(String status) {
  if (status == 'pending') return 'Pending';
  if (status == 'completed') return 'Completed';
  if (status == 'noShow') return 'No-show';
  if (status == 'cancelled') return 'Cancelled';
  return 'Confirmed';
}

// Badge colour for each booking status.
BarberTone statusTone(String status) {
  if (status == 'pending') return BarberTone.amber;
  if (status == 'noShow') return BarberTone.grey;
  if (status == 'cancelled') return BarberTone.red;
  return BarberTone.green;
}

// "13:00" for a booking starting at 780 minutes.
String bookingTime(BarberBookingModel b) {
  final hour = (b.startMinute ~/ 60).toString().padLeft(2, '0');
  final minute = (b.startMinute % 60).toString().padLeft(2, '0');
  return '$hour:$minute';
}

// True when the booking needs a barber in this 30-minute slot.
// A 45-minute booking from 13:00 also holds a barber at 13:30.
bool coversSlot(BarberBookingModel b, int slotStart) {
  final blocks = (b.durationMinutes + 29) ~/ 30;
  final end = b.startMinute + blocks * 30;
  return b.startMinute < slotStart + 30 && end > slotStart;
}

class _BarberBookingStatusScreenState extends State<BarberBookingStatusScreen> {
  // Which list is showing under the selected day.
  bool _showFree = false;

  @override
  void initState() {
    super.initState();
    // Today's hours and barbers come from the saved schedule (Hours tab).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final vm = context.read<ScheduleViewModel>();
      final id = context.read<UserViewModel>().users?.id;
      if (!vm.loaded && !vm.loading && id != null) vm.loadSchedule(id);
      _loadBookings();
      // US72: keep the bell's count up to date while the app is open.
      if (id != null) context.read<BarberAlertsViewModel>().start(id, upcomingDateKeys());
    });
  }

  // How many days ahead the date strip looks (Firestore whereIn allows 30).
  static const _daysAhead = 30;

  // Load bookings from today (Nepal date) for the next 30 days.
  Future<void> _loadBookings() async {
    final id = context.read<UserViewModel>().users?.id;
    if (id == null) return;
    final now = _nowNpt;
    final today = DateTime(now.year, now.month, now.day);
    final dates = [
      for (var i = 0; i < _daysAhead; i++)
        BarberScheduleModel.dateKey(DateTime(today.year, today.month, today.day + i)),
    ];
    await context.read<BarberBookingViewModel>().loadUpcoming(id, dates);
  }

  bool _canUpdate(BarberBookingModel b) {
    final now = _nowNpt;
    final today = BarberScheduleModel.dateKey(DateTime(now.year, now.month, now.day));
    return b.status == 'confirmed' &&
        (b.date.compareTo(today) < 0 ||
            (b.date == today && b.startMinute <= now.hour * 60 + now.minute));
  }

  Future<void> _setStatus(BarberBookingModel b, String status) async {
    final vm = context.read<BarberBookingViewModel>();
    if (vm.savingStatus || vm.loading) return;
    if (!_canUpdate(b) || (status != 'completed' && status != 'noShow')) return;
    final saved = await vm.changeStatus(b.id, status);
    if (!mounted) return;
    if (!saved) {
      AppMessage.show(context,
        title: 'Booking not updated',
        message: AppMessage.friendlyError(vm.statusError,
            fallback: 'Refresh today’s bookings and try again.'),
        type: MessageType.error,
      );
      await _loadBookings();
      return;
    }
    final verb = status == 'completed' ? 'marked completed' : 'marked as no-show';
    showBarberToast(context, '${b.customerName} $verb');
  }

  Future<void> _openStatusSheet(BarberBookingModel b) async {
    if (!_canUpdate(b) || context.read<BarberBookingViewModel>().savingStatus) return;
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _StatusSheet(booking: b),
    );
    if (!mounted || picked == null || picked == b.status) return;
    await _setStatus(b, picked);
  }

  /// US71 – open the appointment details; it can return a new status.
  Future<void> _openAppointment(BarberBookingModel b) async {
    final result = await Navigator.of(context).push<String>(MaterialPageRoute(
      builder: (_) => BarberAppointmentDetailsScreen(
        booking: b,
        barberName: _barberName(b),
        canUpdate: _canUpdate(b) && !context.read<BarberBookingViewModel>().savingStatus,
      ),
    ));
    if (!mounted || result == null) return;
    // US37: the details screen has already cancelled it.
    if (result == 'cancelled') {
      showBarberToast(context, "${b.customerName}'s booking cancelled");
      return;
    }
    // Otherwise it returns 'completed' or 'noShow'.
    if (result == b.status) return;
    await _setStatus(b, result);
  }

  // Used until the saved schedule has loaded.
  static const _fallbackHours = DayHours(9 * 60, 18 * 60);

  static const _shortDays = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
  static const _shortMonths = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];

  /// Current time in Nepal (UTC+5:45), whatever the phone's time zone is.
  DateTime get _nowNpt => DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 45));

  String _hhmm(int minutes) =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';


  @override
  Widget build(BuildContext context) {
    final bookingVm = context.watch<BarberBookingViewModel>();

    final now = _nowNpt;
    final nowMinutes = now.hour * 60 + now.minute;
    final today = DateTime(now.year, now.month, now.day);
    final todayKey = BarberScheduleModel.dateKey(today);
    final selectedKey = bookingVm.selectedDate.isEmpty ? todayKey : bookingVm.selectedDate;
    final selectedDay = DateTime.tryParse(selectedKey) ?? today;
    final isToday = selectedKey == todayKey;

    // Terminal outcomes retain their original chair reservation.
    final booked = bookingVm.bookings.where((b) =>
        ['confirmed', 'completed', 'noShow'].contains(b.status)).toList();
    final requests = bookingVm.bookings.where((b) => b.status == 'pending').toList();
    int value = 0;
    for (final b in booked) {
      if (b.status != 'noShow') value = value + b.price;
    }
    // The started booking still to finish gets "Complete"; the rest get "View".
    final current = booked.where(_canUpdate).firstOrNull;
    // Highlight the booking in progress, or else the next one to come.
    final next = current ??
        booked.where((b) => b.status == 'confirmed' &&
            (!isToday || b.startMinute + b.durationMinutes > nowMinutes)).firstOrNull;

    // US39: today and tomorrow are always in the strip, so the owner can
    // switch to tomorrow even before anyone books it. Later days only show
    // when they have bookings.
    final counts = bookingVm.bookedDates;
    final tomorrowKey = BarberScheduleModel.dateKey(DateTime(today.year, today.month, today.day + 1));
    final stripDates = {todayKey, tomorrowKey, ...counts.keys}.toList()..sort();

    final user = context.watch<UserViewModel>().users;
    final firstName = (user?.firstName ?? '').trim();
    final greeting = firstName.isEmpty ? '${greetingFor(now)}.' : '${greetingFor(now)}, $firstName.';
    final dateLabel = '${_shortDays[now.weekday - 1]}, ${now.day} ${_shortMonths[now.month - 1]}';

    // Salon capacity for the selected day: opening hours, barbers working,
    // and any staff change saved on the Hours tab.
    final schedule = context.watch<ScheduleViewModel>().schedule;
    final weekday = BarberScheduleModel.keyForDate(selectedDay);
    final hours = schedule == null ? _fallbackHours : schedule.hoursOn(selectedDay);
    final normal = schedule?.barbersOnWeekday(weekday) ?? 1;
    final barbers = schedule?.barbersOn(selectedDay) ?? 1;
    final change = schedule?.staffChanges
        .where((c) => c.date == selectedKey)
        .firstOrNull;
    final closed = hours == null || barbers == 0;
    final dayWord = isToday ? 'today' : 'that day';

    // Free times: 30-minute slots with at least one barber free.
    // Past times (today) and breaks are left out.
    final breaks = schedule?.breaksOn(weekday) ?? const <ScheduleBreak>[];
    final List<(int, int)> freeSlots = [];
    if (!closed) {
      for (var start = hours.open; start + 30 <= hours.close; start += 30) {
        if (isToday && start + 30 <= nowMinutes) continue;
        if (breaks.any((b) => b.start < start + 30 && b.end > start)) continue;
        final used = booked.where((b) => coversSlot(b, start)).length;
        if (used < barbers) freeSlots.add((start, barbers - used));
      }
    }

    return Scaffold(
      backgroundColor: BarberColors.paper,
      body: DecoratedBox(
        decoration: barberPageBackground,
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: _loadBookings,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(18, 26, 18, 40),
              children: [
                // Date and greeting, styled like the customer page headers.
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(dateLabel, style: barberText(11, weight: FontWeight.w600, color: BarberColors.green, spacing: 1.2)),
                          const SizedBox(height: 4),
                          Semantics(
                            header: true,
                            child: Text(greeting, style: barberText(25, weight: FontWeight.w700, spacing: -0.6, height: 1.15)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    const BarberAlertsBell(),
                  ],
                ),
                const SizedBox(height: 18),

                // Today, tomorrow and every later day with bookings.
                SizedBox(
                  height: 100,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: stripDates.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, i) => _dateChip(
                      stripDates[i],
                      today: today,
                      count: counts[stripDates[i]] ?? 0,
                      selected: stripDates[i] == selectedKey,
                    ),
                  ),
                ),
                if (counts.isEmpty && !bookingVm.loading)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text('No bookings in the next $_daysAhead days yet.',
                        style: barberText(12, color: BarberColors.muted)),
                  ),
                const SizedBox(height: 16),

                // Day summary for the selected day, the same card as the profile stats.
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
                  decoration: BoxDecoration(
                    color: BarberColors.surface,
                    border: Border.all(color: BarberColors.line),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: IntrinsicHeight(
                    child: Row(
                      children: [
                        _summary('${booked.length}', 'appointment${booked.length == 1 ? '' : 's'}'),
                        VerticalDivider(color: BarberColors.line, width: 1),
                        _summary('Rs. $value', 'booked value'),
                        VerticalDivider(color: BarberColors.line, width: 1),
                        if (closed)
                          _summary('Closed', dayWord)
                        else if (barbers < normal)
                          _summary('$barbers of $normal', 'barbers $dayWord')
                        else
                          _summary('$barbers', 'barber${barbers == 1 ? '' : 's'} $dayWord'),
                      ],
                    ),
                  ),
                ),

                // Older pending requests (new bookings are accepted automatically)
                if (requests.isNotEmpty) ...[
                  BarberSectionRow('Pending requests', trailing: BarberBadge('${requests.length}', tone: BarberTone.amber)),
                  for (final b in requests)
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: BarberColors.surface,
                        border: Border.all(color: BarberColors.line),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Text(bookingTime(b), style: barberText(14, weight: FontWeight.w700)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(b.customerName, style: barberText(14, weight: FontWeight.w700)),
                                const SizedBox(height: 2),
                                Text('${b.service} · Rs. ${b.price}', style: barberText(12, color: BarberColors.muted)),
                              ],
                            ),
                          ),
                          const BarberBadge('Pending', tone: BarberTone.amber),
                        ],
                      ),
                    ),
                ],

                // Reduced-staff day (Hours → Staff changes).
                if (change != null && !closed && barbers < normal)
                  _staffBanner(
                    '${normal - barbers} barber${normal - barbers == 1 ? '' : 's'} off $dayWord'
                        '${change.reason.isEmpty ? '' : ' (${change.reason})'} · $barbers of $normal working',
                  ),

                // Booked appointments on the selected day, in time order.
                BarberSectionRow(
                  isToday ? 'Today' : formatLongDate(selectedDay),
                  trailing: Text(
                    closed ? 'NPT' : '${_hhmm(hours.open)} – ${_hhmm(hours.close)} · NPT',
                    style: barberText(12, color: BarberColors.muted),
                  ),
                ),
                if (bookingVm.loading || bookingVm.savingStatus)
                  Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: LinearProgressIndicator(minHeight: 2, color: BarberColors.green, backgroundColor: BarberColors.soft),
                  ),
                if (bookingVm.error != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.fromLTRB(13, 4, 4, 4),
                    decoration: BoxDecoration(color: BarberColors.redSoft, borderRadius: BorderRadius.circular(12)),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text("Couldn't load your bookings. ${AppMessage.friendlyError(bookingVm.error)}",
                              style: barberText(12.5, color: BarberColors.red, height: 1.3)),
                        ),
                        TextButton(
                          onPressed: _loadBookings,
                          child: Text('Try again', style: barberText(12.5, weight: FontWeight.w700, color: BarberColors.green)),
                        ),
                      ],
                    ),
                  ),
                _listSwitch(booked.length, freeSlots.length),
                const SizedBox(height: 12),
                if (_showFree)
                  if (closed)
                    _closedCard(change?.reason ?? '', dayWord)
                  else if (freeSlots.isEmpty)
                    _noFreeTimes(isToday)
                  else
                    _freeTimes(freeSlots, barbers, selectedDay, isToday)
                else if (booked.isEmpty && closed)
                  _closedCard(change?.reason ?? '', dayWord)
                else if (booked.isEmpty && !bookingVm.loading && bookingVm.error == null)
                  _emptyDay(isToday)
                else
                  for (final b in booked)
                    _bookingCard(
                      b,
                      isCurrent: identical(b, current),
                      isNext: identical(b, next),
                      isPast: isToday && b.startMinute + b.durationMinutes <= nowMinutes && b.status != 'confirmed',
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static const _monthNames = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  // One date in the strip: day name, date, month and how many are booked.
  Widget _dateChip(String key, {required DateTime today, required int count, required bool selected}) {
    final day = DateTime.tryParse(key) ?? today;
    final diff = DateTime(day.year, day.month, day.day).difference(today).inDays;
    final top = diff == 0 ? 'TODAY' : diff == 1 ? 'TMRW' : _shortDays[day.weekday - 1];
    final ink = selected ? BarberColors.onGreen : BarberColors.ink;
    final muted = selected ? BarberColors.onGreen.withValues(alpha: 0.75) : BarberColors.muted;
    final booked = count == 0 ? 'None' : '$count booked';

    return Semantics(
      button: true,
      selected: selected,
      label: '${formatLongDate(day)}, $booked',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.read<BarberBookingViewModel>().selectDate(key),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 68,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? BarberColors.green : BarberColors.surface,
            border: Border.all(color: selected ? BarberColors.green : BarberColors.line),
            borderRadius: BorderRadius.circular(16),
          ),
          // Scale down instead of overflowing with large phone text sizes.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(top, style: barberText(10, weight: FontWeight.w600, color: muted, spacing: 1)),
                const SizedBox(height: 3),
                Text('${day.day}', style: barberText(20, weight: FontWeight.w700, color: ink, height: 1.1)),
                Text(_monthNames[day.month - 1], style: barberText(11, color: muted)),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: count == 0
                        ? Colors.transparent
                        : selected ? BarberColors.onGreen.withValues(alpha: 0.2) : BarberColors.mint,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(count == 0 ? '–' : '$count',
                      style: barberText(10.5, weight: FontWeight.w700, color: selected ? BarberColors.onGreen : BarberColors.greenDark)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Shown when the chosen day has no bookings.
  Widget _emptyDay(bool isToday) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 18),
      decoration: BoxDecoration(
        color: BarberColors.surface,
        border: Border.all(color: BarberColors.line),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        children: [
          Icon(Icons.event_available_outlined, color: BarberColors.muted, size: 28),
          const SizedBox(height: 8),
          Text(isToday ? 'No bookings today yet' : 'No bookings this day',
              style: barberText(15, weight: FontWeight.w700)),
          const SizedBox(height: 3),
          Text('New bookings show up here. Pull down to refresh.',
              textAlign: TextAlign.center, style: barberText(12, color: BarberColors.muted)),
        ],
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
          Icon(Icons.person_off_outlined, size: 18, color: BarberColors.amber),
          const SizedBox(width: 9),
          Expanded(child: Text(text, style: barberText(13, weight: FontWeight.w700, height: 1.3))),
        ],
      ),
    );
  }

  Widget _closedCard(String reason, String dayWord) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: BarberColors.surface,
        border: Border.all(color: BarberColors.line),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        children: [
          Icon(Icons.storefront_outlined, color: BarberColors.muted),
          const SizedBox(height: 6),
          Text('Closed $dayWord${reason.isEmpty ? '' : ' · $reason'}', style: barberText(15, weight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text('Change this on the Hours tab.', style: barberText(12, color: BarberColors.muted)),
        ],
      ),
    );
  }

  // One booked appointment: time on the left, customer and service in the
  // middle, then Complete (in progress) or View. The next one is highlighted.
  // The named barber on this booking's chair, or null (no named barbers).
  String? _barberName(BarberBookingModel b) {
    final schedule = context.read<ScheduleViewModel>().schedule;
    if (schedule == null || !schedule.hasNamedBarbers) return null;
    return schedule.barberOnChair(b.chair)?.name ?? 'No barber listed';
  }

  Widget _bookingCard(BarberBookingModel b, {required bool isCurrent, required bool isNext, required bool isPast}) {
    final busy = context.watch<BarberBookingViewModel>().savingStatus;
    final barber = _barberName(b);
    final end = b.startMinute + b.durationMinutes;

    return Opacity(
      opacity: isPast ? 0.6 : 1,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: isNext ? BarberColors.greenSoft : BarberColors.surface,
          border: Border.all(color: isNext ? BarberColors.green : BarberColors.line, width: isNext ? 1.5 : 1),
          borderRadius: BorderRadius.circular(16),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: busy ? null : () => _openAppointment(b),
          onLongPress: busy || !_canUpdate(b) ? null : () => _openStatusSheet(b),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 13, 6, 13),
            child: Row(
              children: [
                // Time column
                SizedBox(
                  width: 54,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(bookingTime(b), style: barberText(15, weight: FontWeight.w700)),
                      Text(_hhmm(end), style: barberText(11.5, color: BarberColors.muted)),
                    ],
                  ),
                ),
                Container(width: 1, height: 38, color: BarberColors.line),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (isNext) ...[
                        Text(isCurrent ? 'IN PROGRESS' : 'UP NEXT',
                            style: barberText(10, weight: FontWeight.w700, color: BarberColors.green, spacing: 1.2)),
                        const SizedBox(height: 2),
                      ],
                      Text(b.customerName,
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: barberText(14.5, weight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text('${b.service} · ${b.durationMinutes} min · Rs. ${b.price}',
                          maxLines: 2, overflow: TextOverflow.ellipsis,
                          style: barberText(12, color: BarberColors.muted, height: 1.3)),
                      if (barber != null) ...[
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Icon(Icons.person_outline, size: 13, color: BarberColors.green),
                            const SizedBox(width: 3),
                            Flexible(
                              child: Text('with $barber',
                                  maxLines: 1, overflow: TextOverflow.ellipsis,
                                  style: barberText(12, weight: FontWeight.w700, color: BarberColors.greenDark)),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                if (b.status != 'confirmed') ...[
                  const SizedBox(width: 6),
                  BarberBadge(statusLabel(b.status), tone: statusTone(b.status)),
                ] else if (b.walkIn) ...[
                  const SizedBox(width: 6),
                  const BarberBadge('Walk-in', tone: BarberTone.grey),
                ],
                TextButton(
                  onPressed: busy ? null : (isCurrent ? () => _setStatus(b, 'completed') : () => _openAppointment(b)),
                  child: Text(
                    isCurrent ? 'Complete' : 'View',
                    style: barberText(13, weight: FontWeight.w700, color: BarberColors.green),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // "Booked 3 | Free 12" switch above the list.
  Widget _listSwitch(int bookedCount, int freeCount) {
    Widget option(String label, int count, bool free) {
      final selected = _showFree == free;
      return Expanded(
        child: Semantics(
          button: true,
          selected: selected,
          child: InkWell(
            borderRadius: BorderRadius.circular(11),
            onTap: () => setState(() => _showFree = free),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              constraints: const BoxConstraints(minHeight: 42),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? BarberColors.surface : Colors.transparent,
                borderRadius: BorderRadius.circular(11),
                boxShadow: selected
                    ? const [BoxShadow(color: Color(0x14000000), blurRadius: 6, offset: Offset(0, 2))]
                    : null,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(label,
                        overflow: TextOverflow.ellipsis,
                        style: barberText(13.5, weight: FontWeight.w700,
                            color: selected ? BarberColors.ink : BarberColors.muted)),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                    decoration: BoxDecoration(
                      color: selected ? BarberColors.mint : BarberColors.line,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('$count',
                        style: barberText(11, weight: FontWeight.w700,
                            color: selected ? BarberColors.greenDark : BarberColors.muted)),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: BarberColors.soft, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          option('Booked', bookedCount, false),
          const SizedBox(width: 4),
          option('Free', freeCount, true),
        ],
      ),
    );
  }

  // Free times as a grid of chips: "10:30" and how many barbers are free.
  // Tapping one adds a walk-in at that time.
  Widget _freeTimes(List<(int, int)> slots, int barbers, DateTime day, bool isToday) {
    final busy = context.watch<BarberBookingViewModel>().addingWalkIn;
    final freeStarts = {for (final (start, _) in slots) start};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            children: [
              Icon(Icons.touch_app_outlined, size: 16, color: BarberColors.muted),
              const SizedBox(width: 6),
              Expanded(
                child: Text('Tap a time to add a walk-in.',
                    style: barberText(12.5, color: BarberColors.muted)),
              ),
            ],
          ),
        ),
        // Three times per row that fill the width.
        LayoutBuilder(
          builder: (context, box) {
            final tileWidth = (box.maxWidth - 16) / 3;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (start, free) in slots)
                  Semantics(
                    container: true,
                    button: true,
                    label: '${_hhmm(start)}, $free of $barbers free. Add walk-in',
                    excludeSemantics: true,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(13),
                      onTap: busy ? null : () {
                        // Free minutes in a row from this time (for longer services).
                        var freeMinutes = 0;
                        while (freeStarts.contains(start + freeMinutes)) {
                          freeMinutes += 30;
                        }
                        _openWalkIn(start, free, barbers, freeMinutes, day, isToday);
                      },
                      child: Container(
                        width: tileWidth,
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
                        decoration: BoxDecoration(
                          color: BarberColors.surface,
                          border: Border.all(color: BarberColors.line),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(child: Text(_hhmm(start), style: barberText(15, weight: FontWeight.w700))),
                                Icon(Icons.add, size: 16, color: BarberColors.green),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(barbers == 1 ? 'Free' : '$free of $barbers free',
                                maxLines: 1, overflow: TextOverflow.ellipsis,
                                style: barberText(11.5, weight: FontWeight.w700,
                                    color: free == barbers ? BarberColors.green : BarberColors.amber)),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  // Open the walk-in form for a free time, then save what the owner entered.
  // Named barbers working on [day] with no booking in the half hour at [start].
  List<SalonBarber> _freeBarbersAt(DateTime day, int start) {
    final schedule = context.read<ScheduleViewModel>().schedule;
    if (schedule == null || !schedule.hasNamedBarbers) return [];
    final block = start ~/ 30;
    final busy = {
      for (final b in context.read<BarberBookingViewModel>().bookings)
        if (b.date == BarberScheduleModel.dateKey(day) &&
            ['confirmed', 'pending', 'completed', 'noShow'].contains(b.status) &&
            block >= b.startMinute ~/ 30 &&
            block < (b.startMinute + reservedMinutesFor(b.durationMinutes)) ~/ 30)
          b.chair,
    };
    return [
      for (final chair in schedule.chairsOn(day))
        if (!busy.contains(chair) && schedule.barberOnChair(chair) != null) schedule.barberOnChair(chair)!,
    ];
  }

  Future<void> _openWalkIn(int start, int free, int barbers, int freeMinutes, DateTime day, bool isToday) async {
    final user = context.read<UserViewModel>().users;
    if (user == null) return;
    final services = [...serviceCatalog, ...user.ownServices]
        .where((s) => user.services.contains(s.id))
        .toList();
    if (services.isEmpty) {
      showBarberToast(context, 'Add your services on the Services tab first');
      return;
    }
    final request = await showModalBottomSheet<WalkInRequest>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BarberWalkInSheet(
        barbers: _freeBarbersAt(day, start),
        timeLabel: _hhmm(start),
        dayLabel: isToday ? 'Today' : formatLongDate(day),
        freeChairs: free,
        totalChairs: barbers,
        freeMinutes: freeMinutes,
        services: services,
        prices: user.prices,
        durations: user.durations,
      ),
    );
    if (!mounted || request == null) return;

    final vm = context.read<BarberBookingViewModel>();
    final saved = await vm.addWalkIn(
      barberId: user.id,
      date: day,
      startMinute: start,
      serviceIds: request.serviceIds,
      name: request.name,
      phone: request.phone,
      chair: request.chair,
    );
    if (!mounted) return;
    if (!saved) {
      // Our own messages ("That time is no longer free…") read well as they are.
      final error = vm.walkInError ?? '';
      AppMessage.show(context,
        title: 'Walk-in not added',
        message: error.startsWith('Bad state: ')
            ? error.substring('Bad state: '.length)
            : AppMessage.friendlyError(error, fallback: 'Refresh and try again.'),
        type: MessageType.error,
      );
      await _loadBookings();
      return;
    }
    setState(() => _showFree = false);
    final who = request.name.isEmpty ? 'Walk-in' : request.name;
    showBarberToast(context, '$who added at ${_hhmm(start)}');
  }

  // Shown when every time on the chosen day is booked or already past.
  Widget _noFreeTimes(bool isToday) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 18),
      decoration: BoxDecoration(
        color: BarberColors.surface,
        border: Border.all(color: BarberColors.line),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        children: [
          Icon(Icons.event_busy_outlined, color: BarberColors.muted, size: 28),
          const SizedBox(height: 8),
          Text(isToday ? 'No free times left today' : 'Fully booked',
              style: barberText(15, weight: FontWeight.w700)),
          const SizedBox(height: 3),
          Text('Every barber is booked for the rest of the day.',
              textAlign: TextAlign.center, style: barberText(12, color: BarberColors.muted)),
        ],
      ),
    );
  }

  Widget _summary(String value, String label) => Expanded(
    child: Column(
      children: [
        Text(value, style: barberText(17, weight: FontWeight.w700)),
        const SizedBox(height: 2),
        Text(label, style: barberText(11.5, color: BarberColors.muted)),
      ],
    ),
  );
}

/// Modal (Figma `modal` style) to pick a new booking status.
class _StatusSheet extends StatelessWidget {
  const _StatusSheet({required this.booking});
  final BarberBookingModel booking;

  @override
  Widget build(BuildContext context) {
    Widget option(String s, IconData icon, String text) {
      final selected = booking.status == s;
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: selected ? BarberColors.greenSoft : BarberColors.surface,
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
                  Icon(icon, size: 20, color: s == 'cancelled' ? BarberColors.red : BarberColors.green),
                  const SizedBox(width: 12),
                  Expanded(child: Text(text, style: barberText(14, weight: FontWeight.w700))),
                  if (selected) Icon(Icons.check_circle, size: 18, color: BarberColors.green),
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
              decoration: BoxDecoration(color: BarberColors.mint, shape: BoxShape.circle),
              child: Icon(Icons.event_note_outlined, color: BarberColors.green, size: 23),
            ),
          ),
          const SizedBox(height: 8),
          BarberHeading(
            center: true,
            title: 'Update booking',
            copy: '${bookingTime(booking)} · ${booking.customerName} · ${booking.service}',
          ),
          option('completed', Icons.check_circle_outline, 'Mark as completed'),
          option('noShow', Icons.person_off_outlined, 'Mark as no-show'),
          BarberButton(label: 'Close', variant: BarberButtonVariant.quiet, onPressed: () => Navigator.pop(context)),
        ],
      ),
    );
  }
}