import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/barber_theme.dart';
import '../model/barber_booking_model.dart';
import '../model/barber_schedule_model.dart';
import '../viewmodel/barber_booking_view_model.dart';
import '../viewmodel/schedule_view_model.dart';
import '../viewmodel/shared/user_view_model.dart';
import '../widgets/barber_booking_warning.dart';
import '../widgets/barber_button.dart';
import '../widgets/barber_staff_sheet.dart';
import '../widgets/barber_toast.dart';
import '../widgets/shared/app_message.dart';

/// Profile → Barbers: the salon's named barbers. Each barber is one chair,
/// so customers can choose who cuts their hair, and each barber takes one
/// booking at a time.
class BarberBarbersScreen extends StatefulWidget {
  const BarberBarbersScreen({super.key});

  @override
  State<BarberBarbersScreen> createState() => _BarberBarbersScreenState();
}

class _BarberBarbersScreenState extends State<BarberBarbersScreen> {
  static const _short = {'mon': 'Mon', 'tue': 'Tue', 'wed': 'Wed', 'thu': 'Thu', 'fri': 'Fri', 'sat': 'Sat', 'sun': 'Sun'};
  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final vm = context.read<ScheduleViewModel>();
      final id = context.read<UserViewModel>().users?.id;
      if (!vm.loaded && !vm.loading && id != null) vm.loadSchedule(id);
    });
  }

  // Today in Nepal, as a plain date.
  DateTime get _today {
    final t = DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 45));
    return DateTime(t.year, t.month, t.day);
  }

  // The next 30 days, as 'yyyy-MM-dd' (bookings are only taken that far ahead).
  List<DateTime> get _next30 => [for (var i = 0; i < 30; i++) _today.add(Duration(days: i))];

  // "Works every day", "Off Sat, Sun", plus the next date off.
  String _summary(SalonBarber b) {
    final days = BarberScheduleModel.weekdayKeys.where(b.offDays.contains).map((d) => _short[d]).toList();
    final today = BarberScheduleModel.dateKey(_today);
    final next = b.offDates.where((d) => d.compareTo(today) >= 0).toList()..sort();
    final parts = [
      days.isEmpty ? 'Works every day' : days.length == 7 ? 'Off every day' : 'Off ${days.join(', ')}',
      if (next.isNotEmpty) 'off ${_dayMonth(next.first)}${next.length > 1 ? ' +${next.length - 1}' : ''}',
    ];
    return parts.join(' · ');
  }

  String _dayMonth(String key) {
    final d = DateTime.parse(key);
    return '${d.day} ${_months[d.month - 1]}';
  }

  String _initials(String name) {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return '?';
    return words.take(2).map((w) => w.characters.first.toUpperCase()).join();
  }

  // Bookings on [chair] on any of [dates], read fresh. Null if they can't be read.
  Future<List<BarberBookingModel>?> _bookingsFor(int chair, List<String> dates) async {
    final id = context.read<UserViewModel>().users?.id ?? '';
    final booked = await context.read<BarberBookingViewModel>().activeBookingsOn(id, dates);
    return booked?.where((b) => b.chair == chair).toList();
  }

  // Dates in the next 30 days that [after] has off but [before] didn't.
  List<String> _newDaysOff(SalonBarber? before, SalonBarber after) => [
        for (final day in _next30)
          if (!after.worksOn(day) && (before == null || before.worksOn(day))) BarberScheduleModel.dateKey(day),
      ];

  Future<void> _open(BarberScheduleModel schedule, [SalonBarber? barber]) async {
    final vm = context.read<ScheduleViewModel>();
    if (vm.saving) return;
    final chair = barber?.chair ?? schedule.freeChair;
    if (chair == null) return;
    final result = await BarberStaffSheet.show(
      context,
      chair: chair,
      barber: barber,
      takenNames: [for (final b in schedule.barbers) if (b.chair != barber?.chair) b.name],
    );
    if (result == null || !mounted) return;

    final List<SalonBarber> updated;
    List<BarberBookingModel>? affected = [];
    if (result.remove) {
      // Removing: every upcoming booking with them.
      affected = await _bookingsFor(barber!.chair, [for (final d in _next30) BarberScheduleModel.dateKey(d)]);
      updated = [for (final b in schedule.barbers) if (b.chair != barber.chair) b];
    } else {
      final saved = result.barber!;
      final newOff = barber == null ? <String>[] : _newDaysOff(barber, saved);
      if (newOff.isNotEmpty) affected = await _bookingsFor(saved.chair, newOff);
      updated = [
        for (final b in schedule.barbers) if (b.chair != saved.chair) b,
        saved,
      ]..sort((a, b) => a.chair.compareTo(b.chair));
    }
    if (!mounted) return;
    final goAhead = await confirmAffectedBookings(context,
        bookings: affected, confirmLabel: result.remove ? 'Remove anyway' : 'Save anyway');
    if (!goAhead || !mounted) return;

    final ok = await vm.saveBarbers(updated);
    if (!mounted) return;
    if (!ok) {
      AppMessage.show(context,
          title: 'Barbers not saved',
          message: AppMessage.friendlyError(vm.error, fallback: 'Check your connection and try again.'),
          type: MessageType.error);
      return;
    }
    final name = result.remove ? barber!.name : result.barber!.name;
    showBarberToast(context, result.remove ? '$name removed' : barber == null ? '$name added' : '$name saved');
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ScheduleViewModel>();
    final schedule = vm.schedule;

    return Scaffold(
      backgroundColor: BarberColors.paper,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 40),
          children: [
            SizedBox(
              height: 48,
              child: Row(
                children: [
                  BarberIconButton(icon: Icons.arrow_back, tooltip: 'Go back', onPressed: () => Navigator.maybePop(context)),
                  Expanded(child: Text('Barbers', textAlign: TextAlign.center, style: barberText(16, weight: FontWeight.w800))),
                  const SizedBox(width: 42),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text('Your team', style: barberText(24, weight: FontWeight.w800, spacing: -0.6)),
            const SizedBox(height: 6),
            Text(
              'Customers can choose who cuts their hair, or take any free barber. '
              'Each barber takes one booking at a time.',
              style: barberText(13.5, color: BarberColors.muted, height: 1.45),
            ),
            const SizedBox(height: 18),
            if (schedule == null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: vm.loading
                      ? const CircularProgressIndicator(color: BarberColors.green)
                      : Text("Couldn't load your barbers.", style: barberText(13.5, color: BarberColors.muted)),
                ),
              )
            else ...[
              if (!schedule.hasNamedBarbers) _empty(schedule),
              for (final b in schedule.barbers) _tile(schedule, b, vm.saving),
              const SizedBox(height: 8),
              if (schedule.freeChair != null)
                BarberButton(
                  label: schedule.hasNamedBarbers ? 'Add barber' : 'Add your first barber',
                  icon: Icons.person_add_alt_1_outlined,
                  expand: true,
                  onPressed: vm.saving ? null : () => _open(schedule),
                )
              else
                Text('You have the most barbers a salon can list (${BarberScheduleModel.maxTeam}).',
                    textAlign: TextAlign.center, style: barberText(12.5, color: BarberColors.muted)),
            ],
          ],
        ),
      ),
    );
  }

  // Before any barbers are named: explain what changes.
  Widget _empty(BarberScheduleModel schedule) {
    final n = schedule.teamSize;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: BarberColors.mint, borderRadius: BorderRadius.circular(16)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.groups_outlined, color: BarberColors.green),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Right now customers book any of your $n chair${n == 1 ? '' : 's'}. '
              'Add a name for each barber and the team on the Hours tab will follow them. '
              'Bookings already made stay as they are.',
              style: barberText(13, color: BarberColors.greenDark, height: 1.45),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile(BarberScheduleModel schedule, SalonBarber b, bool saving) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: BarberColors.line),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: saving ? null : () => _open(schedule, b),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: BarberColors.mint,
                  child: Text(_initials(b.name), style: barberText(14, weight: FontWeight.w800, color: BarberColors.green)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(b.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: barberText(15, weight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text(_summary(b), style: barberText(12.5, color: BarberColors.muted)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: BarberColors.ink),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
