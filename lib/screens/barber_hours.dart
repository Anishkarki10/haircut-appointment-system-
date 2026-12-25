import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/barber_theme.dart';
import '../model/barber_schedule_model.dart';
import '../viewmodel/barber_booking_view_model.dart';
import '../viewmodel/schedule_view_model.dart';
import '../viewmodel/shared/user_view_model.dart';
import '../widgets/shared/app_message.dart';
import '../widgets/barber_booking_warning.dart';
import '../widgets/barber_brand_header.dart';
import '../widgets/barber_heading.dart';
import '../widgets/barber_switch.dart';
import '../widgets/barber_toast.dart';

class BarberHoursScreen extends StatefulWidget {
  const BarberHoursScreen({super.key});

  @override
  State<BarberHoursScreen> createState() => _BarberHoursScreenState();
}

const _weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const _months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

String _fmt(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
int _mins(TimeOfDay t) => t.hour * 60 + t.minute;
TimeOfDay _time(int minutes) => TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
String _fmtDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

class _BarberHoursScreenState extends State<BarberHoursScreen> {
  // Weekly hours, recurring breaks and days off all use the saved schedule.

  // Inline "edit day" card: the day key being edited ('mon' ... 'sun').
  String? editing;

  // Hours a day had before it was switched to Closed, so switching it back
  // on restores them instead of resetting to 09:00–18:00.
  final Map<String, DayHours> lastHours = {};
  bool editOpen = true;
  TimeOfDay editStart = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay editEnd = const TimeOfDay(hour: 18, minute: 0);
  // Barbers working on the day being edited (defaults to the team size).
  int editBarbers = 1;

  // Recurring breaks form + list.
  String breakDay = 'Monday';
  TimeOfDay breakStart = const TimeOfDay(hour: 12, minute: 0);
  TimeOfDay breakEnd = const TimeOfDay(hour: 12, minute: 30);

  // Days off.
  // Days off are saved in the schedule as 'yyyy-MM-dd' (see BarberScheduleModel).
  DateTime? pickedDayOff;

  // "Staff changes" form: fewer barbers on one date (holiday, sick, ...).
  DateTime? staffDate;
  int staffBarbers = 0;
  String staffReason = '';
  static const _staffReasons = ['Holiday', 'Sick', 'Training'];

  @override
  void initState() {
    super.initState();
    // Load the saved weekly hours once per sign-in.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!context.read<ScheduleViewModel>().loaded) _load();
    });
  }

  Future<void> _load() async {
    final id = context.read<UserViewModel>().users?.id;
    if (id == null) return;
    await context.read<ScheduleViewModel>().loadSchedule(id);
  }

  // ---------------- Actions ----------------

  void _startEditing(String key, DayHours? hours) {
    setState(() {
      editing = key;
      editOpen = hours != null;
      editStart = hours == null ? const TimeOfDay(hour: 9, minute: 0) : _time(hours.open);
      editEnd = hours == null ? const TimeOfDay(hour: 18, minute: 0) : _time(hours.close);
      editBarbers = context.read<ScheduleViewModel>().schedule?.barbersOnWeekday(key) ?? 1;
    });
  }

  Future<void> _saveHours() async {
    final key = editing;
    final vm = context.read<ScheduleViewModel>();
    if (key == null || vm.saving) return;
    if (editOpen && _mins(editEnd) <= _mins(editStart)) {
      showBarberToast(context, 'Closing time must be after opening time');
      return;
    }
    final schedule = vm.schedule;
    if (schedule == null) return;
    final name = BarberScheduleModel.weekdayNames[key]!;
    final previous = schedule.weeklyHours[key];

    // Hours and barbers for this weekday are saved together. A weekday with
    // the normal team size is not listed, so it follows later team changes.
    final dayBarbers = Map.of(schedule.dayBarbers);
    if (schedule.hasNamedBarbers) {
      // Named barbers decide who works; leave the old counts alone.
    } else if (!editOpen || editBarbers == schedule.teamSize) {
      dayBarbers.remove(key);
    } else {
      dayBarbers[key] = editBarbers;
    }
    // US41: warn when the new hours leave booked customers outside them.
    final newHours = editOpen ? DayHours(_mins(editStart), _mins(editEnd)) : null;
    final booked = await context.read<BarberBookingViewModel>()
        .activeBookingsOn(context.read<UserViewModel>().users?.id ?? '', _upcomingDates(key, schedule));
    if (!mounted) return;
    final goAhead = await confirmAffectedBookings(context,
        bookings: booked == null ? null : bookingsOutsideHours(booked, newHours),
        confirmLabel: editOpen ? 'Save anyway' : 'Close anyway');
    if (!goAhead || !mounted) return;
    final ok = await vm.saveSchedule(schedule.copyWith(
      weeklyHours: {
        ...schedule.weeklyHours,
        key: editOpen ? DayHours(_mins(editStart), _mins(editEnd)) : null,
      },
      // A closed day can't keep breaks.
      breaks: editOpen ? null : [for (final b in schedule.breaks) if (b.day != key) b],
      dayBarbers: dayBarbers,
    ));
    if (!mounted) return;
    if (!ok) {
      // Keep the edit card open so nothing the barber chose is lost.
      showBarberToast(context, AppMessage.friendlyError(vm.error));
      return;
    }
    setState(() {
      editing = null;
      if (!editOpen && previous != null) lastHours[key] = previous;
    });
    showBarberToast(context, editOpen ? '$name hours saved' : '$name marked closed');
  }

  /// US76: switch a weekday between open and Closed straight from its row.
  Future<void> _toggleOpen(String key, DayHours? hours) async {
    final vm = context.read<ScheduleViewModel>();
    if (vm.saving) return;
    final name = BarberScheduleModel.weekdayNames[key]!;

    if (hours != null) {
      // US41: warn about customers already booked on this weekday.
      final schedule = vm.schedule;
      if (schedule != null) {
        final booked = await context.read<BarberBookingViewModel>()
            .activeBookingsOn(context.read<UserViewModel>().users?.id ?? '', _upcomingDates(key, schedule));
        if (!mounted) return;
        final goAhead = await confirmAffectedBookings(context, bookings: booked, confirmLabel: 'Close anyway');
        if (!goAhead || !mounted) return;
      }
      // Closing removes that day's breaks, so ask first if there are any.
      final dayBreaks = vm.schedule?.breaksOn(key).length ?? 0;
      if (dayBreaks > 0) {
        final sure = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text('Close on ${name}s?', style: barberText(17, weight: FontWeight.w800)),
            content: Text(
              'Customers won\'t be able to book you on ${name}s. '
                  'Your $dayBreaks break${dayBreaks == 1 ? '' : 's'} on this day will be removed.',
              style: barberText(14, color: BarberColors.muted, height: 1.4),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text('Close day', style: barberText(14, weight: FontWeight.w800, color: BarberColors.red)),
              ),
            ],
          ),
        );
        if (sure != true || !mounted) return;
      }
    }

    final reopened = hours == null ? (lastHours[key] ?? const DayHours(9 * 60, 18 * 60)) : null;
    final ok = await vm.setDayHours(key, reopened);
    if (!mounted) return;
    if (!ok) {
      showBarberToast(context, AppMessage.friendlyError(vm.error));
      return;
    }
    setState(() {
      if (hours != null) {
        lastHours[key] = hours;
      }
      if (editing == key) editing = null;
    });
    showBarberToast(
      context,
      hours != null
          ? '$name marked closed'
          : '$name open ${formatMinutes(reopened!.open)}–${formatMinutes(reopened.close)}',
    );
  }

  /// Time picker that snaps to the nearest half hour (bookings use 30-minute slots).
  Future<TimeOfDay?> _pickTime(TimeOfDay initial) async {
    final t = await showTimePicker(
      context: context,
      initialTime: initial,
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (t == null) return null;
    final rounded = ((t.hour * 60 + t.minute + 15) ~/ 30) * 30;
    return TimeOfDay(hour: (rounded ~/ 60).clamp(0, 23), minute: rounded >= 24 * 60 ? 30 : rounded % 60);
  }

  Future<void> _addBreak() async {
    final vm = context.read<ScheduleViewModel>();
    if (vm.saving) return;
    if (_mins(breakEnd) <= _mins(breakStart)) {
      showBarberToast(context, 'Break must end after it starts');
      return;
    }
    final schedule = vm.schedule;
    final key = BarberScheduleModel.weekdayKeys[_weekdays.indexOf(breakDay)];
    final hours = schedule?.weeklyHours[key];
    if (hours == null) {
      showBarberToast(context, 'You are closed on $breakDay');
      return;
    }
    if (_mins(breakStart) < hours.open || _mins(breakEnd) > hours.close) {
      showBarberToast(context, 'Break must be within your $breakDay hours');
      return;
    }
    if (schedule == null) return;
    final saved = ScheduleBreak(key, _mins(breakStart), _mins(breakEnd));
    if (schedule.breaks.contains(saved)) {
      showBarberToast(context, 'This break is already saved');
      return;
    }
    if (schedule.breaks.length >= 35) {
      showBarberToast(context, 'Maximum 35 recurring breaks');
      return;
    }
    final ok = await vm.saveSchedule(schedule.copyWith(breaks: [...schedule.breaks, saved]));
    if (!mounted) return;
    showBarberToast(context, ok ? 'Break saved on $breakDay' : AppMessage.friendlyError(vm.error));
  }

  Future<void> _removeBreak(ScheduleBreak entry) async {
    final vm = context.read<ScheduleViewModel>();
    final schedule = vm.schedule;
    if (schedule == null || vm.saving) return;
    final ok = await vm.saveSchedule(schedule.copyWith(
      breaks: [for (final b in schedule.breaks) if (b != entry) b],
    ));
    if (!mounted) return;
    showBarberToast(context, ok ? 'Break removed' : AppMessage.friendlyError(vm.error));
  }

  /// Staff changes from today on, soonest first.
  List<StaffChange> _upcomingStaffChanges(BarberScheduleModel schedule) => [
        for (final c in schedule.staffChanges)
          if (c.date.compareTo(_todayKey) >= 0) c,
      ]..sort((a, b) => a.date.compareTo(b.date));

  Future<void> _pickStaffDate(BarberScheduleModel schedule) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
      initialDate: staffDate ?? now.add(const Duration(days: 1)),
      helpText: 'Date with fewer barbers',
    );
    if (picked == null || !mounted) return;
    setState(() {
      staffDate = picked;
      // Start one below the normal number for that weekday.
      final normal = schedule.barbersOnWeekday(BarberScheduleModel.keyForDate(picked));
      staffBarbers = (normal - 1).clamp(0, normal);
    });
  }

  /// Save "N barbers on this date", replacing any earlier change for it.
  Future<void> _saveStaffChange(BarberScheduleModel schedule) async {
    final vm = context.read<ScheduleViewModel>();
    final d = staffDate;
    if (vm.saving) return;
    if (d == null) {
      _pickStaffDate(schedule);
      return;
    }
    final weekday = BarberScheduleModel.keyForDate(d);
    if (schedule.isClosedOn(weekday) || schedule.isDayOff(d)) {
      showBarberToast(context, 'You are already closed on that day');
      return;
    }
    final normal = schedule.barbersOnWeekday(weekday);
    if (staffBarbers >= normal) {
      showBarberToast(context, 'That is your normal number of barbers for that day');
      return;
    }
    final key = BarberScheduleModel.dateKey(d);
    final ok = await vm.saveSchedule(schedule.copyWith(staffChanges: [
      // Past changes are dropped while saving, so the list never grows forever.
      for (final c in _upcomingStaffChanges(schedule)) if (c.date != key) c,
      StaffChange(key, staffBarbers, reason: staffReason),
    ]));
    if (!mounted) return;
    if (!ok) {
      showBarberToast(context, AppMessage.friendlyError(vm.error));
      return;
    }
    setState(() {
      staffDate = null;
      staffReason = '';
    });
    showBarberToast(context,
        '${d.day} ${_months[d.month - 1]}: $staffBarbers of $normal barber${normal == 1 ? '' : 's'}');
  }

  Future<void> _removeStaffChange(BarberScheduleModel schedule, StaffChange change) async {
    final vm = context.read<ScheduleViewModel>();
    if (vm.saving) return;
    final ok = await vm.saveSchedule(schedule.copyWith(staffChanges: [
      for (final c in _upcomingStaffChanges(schedule)) if (c.date != change.date) c,
    ]));
    if (!mounted) return;
    final d = DateTime.parse(change.date);
    showBarberToast(context,
        ok ? '${d.day} ${_months[d.month - 1]} back to the normal team' : AppMessage.friendlyError(vm.error));
  }

  // "Staff changes" section: form plus the list of upcoming changes.
  List<Widget> _staffSection(BarberScheduleModel schedule, bool saving) {
    final d = staffDate;
    final normal = d == null ? schedule.teamSize : schedule.barbersOnWeekday(BarberScheduleModel.keyForDate(d));
    return [
      const SizedBox(height: 26),
      Text('Staff changes', style: barberText(16, weight: FontWeight.w800)),
      const SizedBox(height: 4),
      Text('Someone on holiday? Reduce barbers for a specific date.',
          style: barberText(12.5, color: BarberColors.muted, height: 1.35)),
      const SizedBox(height: 10),
      _card(
        children: [
          _label('Date'),
          _box(
            onTap: () => _pickStaffDate(schedule),
            child: Row(
              children: [
                Expanded(
                  child: Text(d == null ? 'dd/mm/yyyy' : _fmtDate(d),
                      style: barberText(15, color: d == null ? BarberColors.muted : BarberColors.ink)),
                ),
                const Icon(Icons.calendar_today_outlined, size: 18, color: BarberColors.ink),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _label('Barbers that day'),
          _box(
            child: Row(
              children: [
                _stepButton(Icons.remove, 'Fewer barbers that day',
                    d == null || staffBarbers <= 0 ? null : () => setState(() => staffBarbers--)),
                Expanded(
                  child: Text(
                    d == null
                        ? 'Pick a date first'
                        : staffBarbers == 0
                            ? 'Closed that day'
                            : '$staffBarbers of $normal barber${normal == 1 ? '' : 's'}',
                    textAlign: TextAlign.center,
                    style: barberText(d == null ? 13 : 16,
                        weight: FontWeight.w800, color: d == null ? BarberColors.muted : BarberColors.ink),
                  ),
                ),
                _stepButton(Icons.add, 'More barbers that day',
                    d == null || staffBarbers >= normal - 1 ? null : () => setState(() => staffBarbers++)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _label('Reason (optional)'),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final r in _staffReasons)
                ChoiceChip(
                  label: Text(r, style: barberText(13, weight: FontWeight.w700,
                      color: staffReason == r ? Colors.white : BarberColors.ink)),
                  selected: staffReason == r,
                  showCheckmark: false,
                  selectedColor: BarberColors.green,
                  backgroundColor: BarberColors.soft,
                  side: BorderSide.none,
                  onSelected: (on) => setState(() => staffReason = on ? r : ''),
                ),
            ],
          ),
          const SizedBox(height: 14),
          _primaryButton(saving ? 'Saving...' : 'Save staff change', saving ? null : () => _saveStaffChange(schedule)),
        ],
      ),
      for (final c in _upcomingStaffChanges(schedule))
        Container(
          margin: const EdgeInsets.only(top: 8),
          padding: const EdgeInsets.fromLTRB(13, 4, 4, 4),
          decoration: BoxDecoration(
            color: BarberColors.cream,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const Icon(Icons.person_off_outlined, size: 18, color: BarberColors.amber),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  () {
                    final day = DateTime.parse(c.date);
                    final of = schedule.barbersOnWeekday(BarberScheduleModel.keyForDate(day));
                    final count = c.barbers == 0 ? 'closed' : '${c.barbers} of $of barbers';
                    return '${_dayOffLabel(c.date)} · $count${c.reason.isEmpty ? '' : ' · ${c.reason}'}';
                  }(),
                  style: barberText(13, weight: FontWeight.w700, height: 1.3),
                ),
              ),
              TextButton(
                onPressed: saving ? null : () => _removeStaffChange(schedule, c),
                child: Text('Remove', style: barberText(12.5, weight: FontWeight.w800, color: BarberColors.green)),
              ),
            ],
          ),
        ),
    ];
  }

  Future<void> _pickDayOff() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
      initialDate: pickedDayOff ?? now.add(const Duration(days: 1)),
      helpText: 'Choose a day off',
    );
    if (picked != null && mounted) setState(() => pickedDayOff = picked);
  }

  // Today's date key; earlier days off are no longer shown or kept.
  String get _todayKey => BarberScheduleModel.dateKey(DateTime.now());

  /// The next 30 dates on weekday [key] that aren't blocked, as 'yyyy-MM-dd'.
  /// Bookings are only taken that far ahead on the Today tab.
  List<String> _upcomingDates(String key, BarberScheduleModel schedule) {
    final today = DateTime.parse(_todayKey);
    return [
      for (var i = 0; i < 30; i++)
        if (BarberScheduleModel.keyForDate(DateTime(today.year, today.month, today.day + i)) == key)
          BarberScheduleModel.dateKey(DateTime(today.year, today.month, today.day + i)),
    ].where((d) => !schedule.daysOff.contains(d)).toList();
  }

  /// Blocked days from today on, oldest first.
  List<String> _upcomingDaysOff(BarberScheduleModel schedule) =>
      [for (final d in schedule.daysOff) if (d.compareTo(_todayKey) >= 0) d]..sort();

  /// "Friday 18 June 2027" for a 'yyyy-MM-dd' key.
  String _dayOffLabel(String key) {
    final d = DateTime.parse(key);
    return '${_weekdays[d.weekday - 1]} ${d.day} ${_months[d.month - 1]} ${d.year}';
  }

  /// US77: block the picked date so customers can't book it.
  Future<void> _blockDayOff() async {
    final d = pickedDayOff;
    if (d == null) {
      _pickDayOff();
      return;
    }
    final vm = context.read<ScheduleViewModel>();
    final schedule = vm.schedule;
    if (schedule == null || vm.saving) return;
    final key = BarberScheduleModel.dateKey(d);
    if (schedule.daysOff.contains(key)) {
      showBarberToast(context, 'That day is already blocked');
      return;
    }
    if (schedule.isClosedOn(BarberScheduleModel.keyForDate(d))) {
      showBarberToast(context, 'You are already closed on ${_weekdays[d.weekday - 1]}s');
      return;
    }
    // US35: warn before blocking a day customers have already booked.
    final barberId = context.read<UserViewModel>().users?.id ?? '';
    final booked = await context.read<BarberBookingViewModel>().activeBookingsOn(barberId, [key]);
    if (!mounted) return;
    final goAhead = await confirmAffectedBookings(context, bookings: booked, confirmLabel: 'Block anyway');
    if (!goAhead || !mounted) return;
    // Past days off are dropped while saving, so the list never grows forever.
    final ok = await vm.saveSchedule(schedule.copyWith(daysOff: [..._upcomingDaysOff(schedule), key]..sort()));
    if (!mounted) return;
    if (!ok) {
      showBarberToast(context, AppMessage.friendlyError(vm.error));
      return;
    }
    setState(() => pickedDayOff = null);
    showBarberToast(context, '${d.day} ${_months[d.month - 1]} blocked');
  }

  /// Unblock a day so its slots can be booked again.
  Future<void> _removeDayOff(String key) async {
    final vm = context.read<ScheduleViewModel>();
    final schedule = vm.schedule;
    if (schedule == null || vm.saving) return;
    final ok = await vm.saveSchedule(
        schedule.copyWith(daysOff: [for (final d in _upcomingDaysOff(schedule)) if (d != key) d]));
    if (!mounted) return;
    final d = DateTime.parse(key);
    showBarberToast(context,
        ok ? '${d.day} ${_months[d.month - 1]} is bookable again' : AppMessage.friendlyError(vm.error));
  }

  // ---------------- Pieces ----------------

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(text, style: barberText(12, weight: FontWeight.w700, color: BarberColors.muted)),
  );

  Widget _box({required Widget child, VoidCallback? onTap}) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(13),
        side: const BorderSide(color: BarberColors.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13), child: child),
      ),
    );
  }

  Widget _timeField(String label, TimeOfDay value, ValueChanged<TimeOfDay> onPicked) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(label),
          _box(
            onTap: () async {
              final t = await _pickTime(value);
              if (t != null && mounted) setState(() => onPicked(t));
            },
            child: Row(
              children: [
                Expanded(child: Text(_fmt(value), style: barberText(15))),
                const Icon(Icons.schedule, size: 18, color: BarberColors.ink),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _card({required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.fromLTRB(13, 14, 13, 13),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: BarberColors.line),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    );
  }

  Widget _primaryButton(String label, VoidCallback? onPressed) {
    return SizedBox(
      height: 46,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: BarberColors.green,
          foregroundColor: Colors.white,
          elevation: 3,
          shadowColor: BarberColors.green.withValues(alpha: 0.3),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
        ),
        child: Text(label, style: barberText(14, weight: FontWeight.w800, color: Colors.white)),
      ),
    );
  }

  Widget _dayRow(String key, DayHours? hours, bool saving, int barbers, bool custom, {bool last = false}) {
    final closed = hours == null;
    final name = BarberScheduleModel.weekdayNames[key]!;
    return Container(
      constraints: const BoxConstraints(minHeight: 58),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
          border: last ? null : const Border(bottom: BorderSide(color: BarberColors.line))),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: barberText(14, weight: FontWeight.w700,
                        color: closed ? BarberColors.muted : BarberColors.ink)),
                const SizedBox(height: 3),
                if (closed)
                // A clear "Closed" label so a day off is obvious at a glance.
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9E5E3),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text('Closed', style: barberText(11, weight: FontWeight.w800, color: BarberColors.red)),
                  )
                else
                  Text('${formatMinutes(hours.open)} – ${formatMinutes(hours.close)}',
                      style: barberText(11.5, color: BarberColors.muted)),
                if (!closed)
                  // Shown in green when this weekday differs from the normal team.
                  Text('$barbers barber${barbers == 1 ? '' : 's'}',
                      style: barberText(11.5, weight: custom ? FontWeight.w800 : FontWeight.w400,
                          color: custom ? BarberColors.green : BarberColors.muted)),
              ],
            ),
          ),
          if (!closed)
            TextButton(
              onPressed: () => _startEditing(key, hours),
              child: Text('Edit', style: barberText(13.5, weight: FontWeight.w800, color: BarberColors.green)),
            ),
          const SizedBox(width: 4),
          Semantics(
            label: closed ? 'Open on $name' : 'Close on $name',
            child: Opacity(
              opacity: saving ? 0.5 : 1,
              child: BarberSwitch(
                value: !closed,
                onChanged: (_) => _toggleOpen(key, hours),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _editCard(String key, bool saving) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: _card(
        children: [
          Text(BarberScheduleModel.weekdayNames[key]!, style: barberText(16, weight: FontWeight.w800)),
          const SizedBox(height: 4),
          Row(
            children: [
              Checkbox(
                value: editOpen,
                visualDensity: VisualDensity.compact,
                activeColor: BarberColors.green,
                onChanged: (v) => setState(() => editOpen = v ?? false),
              ),
              Text('Open', style: barberText(15)),
            ],
          ),
          if (editOpen) ...[
            _timeField('Opens', editStart, (t) => editStart = t),
            _timeField('Closes', editEnd, (t) => editEnd = t),
            // With named barbers, each barber's days off decide this instead.
            if (!(context.read<ScheduleViewModel>().schedule?.hasNamedBarbers ?? false)) ...[
              _label('Barbers on this day'),
              _box(
                child: Row(
                  children: [
                    _stepButton(Icons.remove, 'Fewer barbers on this day',
                        editBarbers <= BarberScheduleModel.minTeam ? null : () => setState(() => editBarbers--)),
                    Expanded(
                      child: Text(
                        '$editBarbers barber${editBarbers == 1 ? '' : 's'}',
                        textAlign: TextAlign.center,
                        style: barberText(16, weight: FontWeight.w800),
                      ),
                    ),
                    _stepButton(Icons.add, 'More barbers on this day',
                        editBarbers >= BarberScheduleModel.maxTeam ? null : () => setState(() => editBarbers++)),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
          ] else
            const SizedBox(height: 8),
          _primaryButton(saving ? 'Saving...' : 'Save hours', saving ? null : _saveHours),
        ],
      ),
    );
  }

  // Shown instead of the week while loading, or if loading failed.
  /// Salon capacity: change how many barbers work on a normal day. That many
  /// customers can book the same 30-minute slot. Saved straight away.
  Future<void> _changeTeam(BarberScheduleModel schedule, int by) async {
    final vm = context.read<ScheduleViewModel>();
    final next = schedule.teamSize + by;
    if (vm.saving || next < BarberScheduleModel.minTeam || next > BarberScheduleModel.maxTeam) return;
    final ok = await vm.saveSchedule(schedule.copyWith(teamSize: next));
    if (!mounted) return;
    if (!ok) showBarberToast(context, AppMessage.friendlyError(vm.error));
  }

  Widget _stepButton(IconData icon, String tooltip, VoidCallback? onTap) {
    return Material(
      color: onTap == null ? BarberColors.soft : BarberColors.mint,
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        icon: Icon(icon, size: 20, color: onTap == null ? BarberColors.muted : BarberColors.green),
      ),
    );
  }

  // "Barbers available" card with a − n + stepper (Figma: Team size).
  Widget _teamCard(BarberScheduleModel schedule, bool saving) {
    if (schedule.hasNamedBarbers) return _namedTeamCard(schedule);
    final n = schedule.teamSize;
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 15),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: BarberColors.line),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.groups_outlined, size: 20, color: BarberColors.green),
              const SizedBox(width: 8),
              Flexible(child: Text('Barbers available', style: barberText(16, weight: FontWeight.w800))),
            ],
          ),
          const SizedBox(height: 4),
          Text('How many customers you can serve at the same time.',
              style: barberText(12.5, color: BarberColors.muted, height: 1.35)),
          const SizedBox(height: 14),
          Row(
            children: [
              _stepButton(Icons.remove, 'Fewer barbers',
                  saving || n <= BarberScheduleModel.minTeam ? null : () => _changeTeam(schedule, -1)),
              Expanded(
                child: Column(
                  children: [
                    Semantics(
                      liveRegion: true,
                      child: Text('$n', style: barberText(30, weight: FontWeight.w800, spacing: -0.5)),
                    ),
                    Text('barber${n == 1 ? '' : 's'} on a normal day',
                        style: barberText(11.5, color: BarberColors.muted)),
                  ],
                ),
              ),
              _stepButton(Icons.add, 'More barbers',
                  saving || n >= BarberScheduleModel.maxTeam ? null : () => _changeTeam(schedule, 1)),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(color: BarberColors.soft, borderRadius: BorderRadius.circular(10)),
            child: Row(
              children: [
                const Icon(Icons.event_available_outlined, size: 15, color: BarberColors.green),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    '$n customer${n == 1 ? '' : 's'} can book each 30-minute slot.',
                    style: barberText(12, weight: FontWeight.w700, color: BarberColors.ink),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // With named barbers, who works each day is set in Profile → Barbers.
  Widget _namedTeamCard(BarberScheduleModel schedule) {
    final names = schedule.barbers.map((b) => b.name).join(', ');
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 15),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: BarberColors.line),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.groups_outlined, size: 20, color: BarberColors.green),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${schedule.barbers.length} barber${schedule.barbers.length == 1 ? '' : 's'}',
                    style: barberText(16, weight: FontWeight.w800)),
                const SizedBox(height: 3),
                Text(names, style: barberText(12.5, color: BarberColors.ink, height: 1.35)),
                const SizedBox(height: 6),
                Text("Each barber's days off are set in Profile → Barbers. The counts below follow them.",
                    style: barberText(12, color: BarberColors.muted, height: 1.35)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _weekStatus(ScheduleViewModel vm) {
    if (vm.error != null && !vm.loaded) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 18),
        child: Column(
          children: [
            Text('Could not load your hours. ${AppMessage.friendlyError(vm.error)}',
                textAlign: TextAlign.center, style: barberText(13, color: BarberColors.muted, height: 1.4)),
            TextButton(
              onPressed: vm.loading ? null : _load,
              child: Text('Try again', style: barberText(14, weight: FontWeight.w800, color: BarberColors.green)),
            ),
          ],
        ),
      );
    }
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 28),
      child: Center(child: CircularProgressIndicator(color: BarberColors.green)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheduleVm = context.watch<ScheduleViewModel>();
    final schedule = scheduleVm.schedule;
    return Scaffold(
      backgroundColor: BarberColors.paper,
      body: DecoratedBox(
        decoration: barberPageBackground,
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 26, 22, 40),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              const BarberBrandHeader(),
              const BarberHeading(
                eyebrow: 'AVAILABILITY',
                title: 'Weekly hours',
                copy: 'Customers can book half-hour slots within these hours (Nepal time). '
                    'Switch a day off to mark it Closed.',
              ),

              // Weekly hours (saved to Firebase)
              if (schedule == null)
                _weekStatus(scheduleVm)
              else ...[
                _teamCard(schedule, scheduleVm.saving),
                // The seven days in one white card, like the customer lists.
                const SizedBox(height: 2),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: BarberColors.line),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      for (final key in BarberScheduleModel.weekdayKeys)
                        _dayRow(key, schedule.weeklyHours[key], scheduleVm.saving,
                            schedule.barbersOnWeekday(key), schedule.dayBarbers.containsKey(key),
                            last: key == BarberScheduleModel.weekdayKeys.last),
                    ],
                  ),
                ),
                if (editing != null) _editCard(editing!, scheduleVm.saving),
              ],

              // Recurring breaks
              const SizedBox(height: 26),
              Text('Recurring breaks', style: barberText(16, weight: FontWeight.w800)),
              const SizedBox(height: 10),
              for (final b in (schedule?.breaks ?? <ScheduleBreak>[]))
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.fromLTRB(13, 6, 4, 6),
                  decoration: BoxDecoration(color: BarberColors.soft, borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    children: [
                      const Icon(Icons.free_breakfast_outlined, size: 18, color: BarberColors.green),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text('${BarberScheduleModel.weekdayNames[b.day]} · ${formatMinutes(b.start)} – ${formatMinutes(b.end)}',
                            style: barberText(13, weight: FontWeight.w700)),
                      ),
                      IconButton(
                        tooltip: 'Remove break',
                        icon: const Icon(Icons.close, size: 18, color: BarberColors.muted),
                        onPressed: scheduleVm.saving ? null : () => _removeBreak(b),
                      ),
                    ],
                  ),
                ),
              _card(
                children: [
                  _label('Day'),
                  DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: breakDay,
                      isExpanded: true,
                      icon: const Icon(Icons.keyboard_arrow_down, size: 20, color: BarberColors.ink),
                      style: barberText(15),
                      borderRadius: BorderRadius.circular(13),
                      items: [for (final d in _weekdays) DropdownMenuItem(value: d, child: Text(d))],
                      onChanged: (v) => setState(() => breakDay = v ?? breakDay),
                    ),
                  ),
                  const SizedBox(height: 4),
                  _timeField('Starts', breakStart, (t) => breakStart = t),
                  _timeField('Ends', breakEnd, (t) => breakEnd = t),
                  _primaryButton(scheduleVm.saving ? 'Saving...' : 'Add break',
                      schedule == null || scheduleVm.saving ? null : _addBreak),
                ],
              ),

              // Day off
              const SizedBox(height: 20),
              _label('Day off'),
              _box(
                onTap: _pickDayOff,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        pickedDayOff == null ? 'dd/mm/yyyy' : _fmtDate(pickedDayOff!),
                        style: barberText(15, color: pickedDayOff == null ? BarberColors.muted : BarberColors.ink),
                      ),
                    ),
                    const Icon(Icons.calendar_today_outlined, size: 18, color: BarberColors.ink),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Material(
                color: BarberColors.cream,
                borderRadius: BorderRadius.circular(15),
                child: InkWell(
                  borderRadius: BorderRadius.circular(15),
                  onTap: _blockDayOff,
                  child: Padding(
                    padding: const EdgeInsets.all(15),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_month_outlined, size: 22, color: BarberColors.ink),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Block a day off', style: barberText(14, weight: FontWeight.w800)),
                              const SizedBox(height: 2),
                              Text('Existing bookings stay confirmed.', style: barberText(12, color: BarberColors.muted)),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right, color: BarberColors.ink),
                      ],
                    ),
                  ),
                ),
              ),
              // Blocked days, soonest first (saved to Firebase).
              if (schedule != null) ...[
                if (_upcomingDaysOff(schedule).isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Text('Blocked days', style: barberText(14, weight: FontWeight.w800)),
                ],
                for (final key in _upcomingDaysOff(schedule))
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.fromLTRB(13, 4, 4, 4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: BarberColors.line),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.event_busy_outlined, size: 18, color: BarberColors.red),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text('${_dayOffLabel(key)} · day off',
                              style: barberText(13, weight: FontWeight.w700)),
                        ),
                        TextButton(
                          onPressed: scheduleVm.saving ? null : () => _removeDayOff(key),
                          child: Text('Remove',
                              style: barberText(12.5, weight: FontWeight.w800, color: BarberColors.green)),
                        ),
                      ],
                    ),
                  ),
                // Fewer barbers on specific dates (salon capacity). With named
                // barbers, their dates off are set in Profile → Barbers instead.
                if (!schedule.hasNamedBarbers) ..._staffSection(schedule, scheduleVm.saving),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
