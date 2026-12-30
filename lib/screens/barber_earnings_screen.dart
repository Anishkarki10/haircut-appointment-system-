// US99: what the salon earned today, this week and this month.
// Opened from Profile. Counts completed bookings only.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/barber_theme.dart';
import '../constants/service_catalog.dart';
import '../model/earnings_summary.dart';
import '../model/booking_slot.dart';
import '../repo/barber_booking_repo.dart';
import '../repo/barber_booking_repo_impl.dart';
import '../viewmodel/earnings_view_model.dart';
import '../widgets/barber_top_bar.dart';
import '../widgets/shared/app_message.dart';

class BarberEarningsScreen extends StatefulWidget {
  const BarberEarningsScreen({super.key, required this.barberId, this.repo, this.today});

  final String barberId;
  final BarberBookingRepo? repo; // tests pass their own
  final DateTime Function()? today; // tests fix the date

  @override
  State<BarberEarningsScreen> createState() => _BarberEarningsScreenState();
}

class _BarberEarningsScreenState extends State<BarberEarningsScreen> {
  late final earnings = EarningsViewModel(
    bookingRepo: widget.repo ?? BarberBookingRepoImpl(),
    today: widget.today,
  );

  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  static const _longMonths = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August',
    'September', 'October', 'November', 'December'];
  static const _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

  @override
  void initState() {
    super.initState();
    earnings.load(widget.barberId);
  }

  @override
  void dispose() {
    earnings.dispose();
    super.dispose();
  }

  // "Monday, 28 December", "27 Dec – 2 Jan" or "December 2026".
  String _periodDates(EarningsPeriod period) {
    final today = (widget.today ?? nepalToday)();
    final start = periodStart(period, today);
    switch (period) {
      case EarningsPeriod.today:
        return '${_days[today.weekday - 1]}, ${today.day} ${_longMonths[today.month - 1]}';
      case EarningsPeriod.week:
        if (start == today) return 'Sunday, ${today.day} ${_longMonths[today.month - 1]}';
        return '${start.day} ${_months[start.month - 1]} – ${today.day} ${_months[today.month - 1]}';
      case EarningsPeriod.month:
        return '${_longMonths[today.month - 1]} ${today.year}';
    }
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: earnings,
      child: Scaffold(
        backgroundColor: BarberColors.paper,
        body: SafeArea(
          child: Builder(builder: (context) => _body(context.watch<EarningsViewModel>())),
        ),
      ),
    );
  }

  Widget _body(EarningsViewModel vm) {
    final period = vm.period;
    return RefreshIndicator(
      color: BarberColors.green,
      onRefresh: () => vm.load(widget.barberId),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
        children: [
          const BarberTopBar(title: 'Earnings'),
          const SizedBox(height: 8),
          Text('YOUR EARNINGS',
              style: barberText(11, weight: FontWeight.w600, color: BarberColors.green, spacing: 1.2)),
          const SizedBox(height: 6),
          Text(_periodDates(period), style: barberText(22, weight: FontWeight.w700, spacing: -0.4)),
          const SizedBox(height: 14),
          _periodPicker(vm),
          const SizedBox(height: 16),
          if (vm.error != null)
            _errorBox(vm)
          else if (!vm.loaded)
            Padding(
              padding: EdgeInsets.only(top: 40),
              child: Center(child: CircularProgressIndicator(color: BarberColors.green)),
            )
          else
            ..._numbers(vm.summary(period), period),
        ],
      ),
    );
  }

  // Today | This week | This month, as three equal buttons.
  Widget _periodPicker(EarningsViewModel vm) {
    const names = {
      EarningsPeriod.today: 'Today',
      EarningsPeriod.week: 'This week',
      EarningsPeriod.month: 'This month',
    };
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: BarberColors.soft, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          for (final p in EarningsPeriod.values)
            Expanded(
              child: Semantics(
                button: true,
                selected: vm.period == p,
                child: InkWell(
                  borderRadius: BorderRadius.circular(11),
                  onTap: () => vm.setPeriod(p),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: vm.period == p ? BarberColors.surface : Colors.transparent,
                      borderRadius: BorderRadius.circular(11),
                      boxShadow: vm.period == p
                          ? [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 6, offset: const Offset(0, 2))]
                          : null,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(names[p]!,
                          style: barberText(13,
                              weight: FontWeight.w600,
                              color: vm.period == p ? BarberColors.ink : BarberColors.muted)),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _visits(int n) => n == 1 ? '1 visit' : '$n visits';

  List<Widget> _numbers(EarningsSummary s, EarningsPeriod period) {
    final visits = _visits(s.visits);
    return [
      // The main number.
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: BarberColors.green, borderRadius: BorderRadius.circular(20)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Earned', style: barberText(13, weight: FontWeight.w600, color: BarberColors.onGreen.withValues(alpha: 0.75))),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(formatRupees(s.earned),
                  style: barberText(34, weight: FontWeight.w700, color: BarberColors.onGreen, spacing: -0.8)),
            ),
            const SizedBox(height: 4),
            Text(s.visits == 0 ? 'No completed visits yet' : '$visits · about ${formatRupees(s.average)} each',
                style: barberText(13, color: BarberColors.onGreen)),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(child: _tile('From app bookings', formatRupees(s.appEarned), _visits(s.visits - s.walkIns))),
          const SizedBox(width: 10),
          Expanded(child: _tile('From walk-ins', formatRupees(s.walkInEarned),
              _visits(s.walkIns))),
        ],
      ),
      const SizedBox(height: 12),
      Container(
        decoration: BoxDecoration(
          color: BarberColors.surface,
          border: Border.all(color: BarberColors.line),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            // Only days up to today are loaded: later today, or earlier and never marked done.
            _line(Icons.schedule, period == EarningsPeriod.today ? 'Still to come today' : 'Booked, not done yet',
                s.upcoming, formatRupees(s.upcomingValue), BarberColors.green),
            Divider(height: 1, color: BarberColors.line, indent: 14, endIndent: 14),
            _line(Icons.person_off_outlined, 'Missed from no-shows', s.noShows, formatRupees(s.noShowLost),
                BarberColors.red),
          ],
        ),
      ),
      const SizedBox(height: 14),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 16, color: BarberColors.muted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Only completed visits count. Mark visits done on the Today tab so they show here. '
              '${period == EarningsPeriod.week ? 'Weeks start on Sunday.' : ''}',
              style: barberText(12, color: BarberColors.muted, height: 1.4),
            ),
          ),
        ],
      ),
    ];
  }

  Widget _tile(String label, String value, String note) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: BarberColors.surface,
        border: Border.all(color: BarberColors.line),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: barberText(12, color: BarberColors.muted)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: barberText(18, weight: FontWeight.w700)),
          ),
          const SizedBox(height: 2),
          Text(note, style: barberText(12, color: BarberColors.muted)),
        ],
      ),
    );
  }

  Widget _line(IconData icon, String label, int count, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          Icon(icon, size: 19, color: color),
          const SizedBox(width: 10),
          Expanded(child: Text('$label ($count)', style: barberText(13.5, weight: FontWeight.w600))),
          Text(value, style: barberText(13.5, weight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _errorBox(EarningsViewModel vm) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: BarberColors.cream, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          Icon(Icons.wifi_off, size: 18, color: BarberColors.amber),
          const SizedBox(width: 10),
          Expanded(child: Text(AppMessage.friendlyError(vm.error), style: barberText(12.5, height: 1.4))),
          TextButton(
            onPressed: vm.loading ? null : () => vm.load(widget.barberId),
            child: Text('Try again', style: barberText(13, weight: FontWeight.w600, color: BarberColors.green)),
          ),
        ],
      ),
    );
  }
}
