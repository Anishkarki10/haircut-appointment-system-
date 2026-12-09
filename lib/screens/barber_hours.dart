import 'package:flutter/material.dart';

import '../constants/barber_theme.dart';
import '../widgets/barber_brand_header.dart';
import '../widgets/barber_heading.dart';
import '../widgets/barber_toast.dart';

class BarberHoursScreen extends StatefulWidget {
  const BarberHoursScreen({super.key});

  @override
  State<BarberHoursScreen> createState() => _BarberHoursScreenState();
}

class _DayHours {
  _DayHours(this.day, this.open, this.close);
  final String day;
  TimeOfDay? open; // null = closed
  TimeOfDay? close;
  bool get isClosed => open == null || close == null;
}

class _Break {
  _Break(this.day, this.start, this.end);
  final String day;
  final TimeOfDay start;
  final TimeOfDay end;
}

const _weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const _months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

String _fmt(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
int _mins(TimeOfDay t) => t.hour * 60 + t.minute;
String _fmtDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

class _BarberHoursScreenState extends State<BarberHoursScreen> {
  // Hours are kept on this screen only; they are not saved to Firebase yet.
  final days = [
    for (final d in ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'])
      _DayHours(d, const TimeOfDay(hour: 9, minute: 0), const TimeOfDay(hour: 18, minute: 0)),
    _DayHours('Saturday', const TimeOfDay(hour: 9, minute: 0), const TimeOfDay(hour: 16, minute: 0)),
    _DayHours('Sunday', null, null),
  ];

  // Inline "edit day" card.
  _DayHours? editing;
  bool editOpen = true;
  TimeOfDay editStart = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay editEnd = const TimeOfDay(hour: 18, minute: 0);

  // Recurring breaks form + list.
  final breaks = <_Break>[];
  String breakDay = 'Monday';
  TimeOfDay breakStart = const TimeOfDay(hour: 12, minute: 0);
  TimeOfDay breakEnd = const TimeOfDay(hour: 12, minute: 30);

  // Days off.
  DateTime? pickedDayOff;
  final daysOff = <DateTime>[];

  // ---------------- Actions ----------------

  void _startEditing(_DayHours d) {
    setState(() {
      editing = d;
      editOpen = !d.isClosed;
      editStart = d.open ?? const TimeOfDay(hour: 9, minute: 0);
      editEnd = d.close ?? const TimeOfDay(hour: 18, minute: 0);
    });
  }

  void _saveHours() {
    final d = editing;
    if (d == null) return;
    if (editOpen && _mins(editEnd) <= _mins(editStart)) {
      showBarberToast(context, 'Closing time must be after opening time');
      return;
    }
    setState(() {
      d.open = editOpen ? editStart : null;
      d.close = editOpen ? editEnd : null;
      editing = null;
    });
    showBarberToast(context, '${d.day} updated');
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

  void _addBreak() {
    if (_mins(breakEnd) <= _mins(breakStart)) {
      showBarberToast(context, 'Break must end after it starts');
      return;
    }
    final hours = days.firstWhere((d) => d.day == breakDay);
    if (hours.isClosed) {
      showBarberToast(context, 'You are closed on $breakDay');
      return;
    }
    if (_mins(breakStart) < _mins(hours.open!) || _mins(breakEnd) > _mins(hours.close!)) {
      showBarberToast(context, 'Break must be within your $breakDay hours');
      return;
    }
    setState(() => breaks.add(_Break(breakDay, breakStart, breakEnd)));
    showBarberToast(context, 'Break added on $breakDay');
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

  void _blockDayOff() {
    final d = pickedDayOff;
    if (d == null) {
      _pickDayOff();
      return;
    }
    if (daysOff.any((x) => DateUtils.isSameDay(x, d))) {
      showBarberToast(context, 'That day is already blocked');
      return;
    }
    setState(() {
      daysOff
        ..add(d)
        ..sort();
      pickedDayOff = null;
    });
    showBarberToast(context, '${d.day} ${_months[d.month - 1]} blocked');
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

  Widget _primaryButton(String label, VoidCallback onPressed) {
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

  Widget _dayRow(_DayHours d) {
    return Container(
      constraints: const BoxConstraints(minHeight: 58),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: BarberColors.line))),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(d.day, style: barberText(14, weight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(
                  d.isClosed ? 'Closed' : '${_fmt(d.open!)} – ${_fmt(d.close!)}',
                  style: barberText(11.5, color: BarberColors.muted),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => _startEditing(d),
            child: Text(d.isClosed ? 'Add' : 'Edit',
                style: barberText(13.5, weight: FontWeight.w800, color: BarberColors.green)),
          ),
        ],
      ),
    );
  }

  Widget _editCard(_DayHours d) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: _card(
        children: [
          Text(d.day, style: barberText(16, weight: FontWeight.w800)),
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
          ] else
            const SizedBox(height: 8),
          _primaryButton('Save hours', _saveHours),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BarberColors.paper,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 40),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            const BarberBrandHeader(),
            const BarberHeading(
              eyebrow: 'AVAILABILITY',
              title: 'Weekly hours',
              copy: 'Customers can book half-hour slots within these hours (Nepal time).',
            ),

            // Weekly hours
            for (final d in days) _dayRow(d),
            if (editing != null) _editCard(editing!),

            // Recurring breaks
            const SizedBox(height: 26),
            Text('Recurring breaks', style: barberText(16, weight: FontWeight.w800)),
            const SizedBox(height: 10),
            for (final b in breaks)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.fromLTRB(13, 6, 4, 6),
                decoration: BoxDecoration(color: BarberColors.soft, borderRadius: BorderRadius.circular(12)),
                child: Row(
                  children: [
                    const Icon(Icons.free_breakfast_outlined, size: 18, color: BarberColors.green),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text('${b.day} · ${_fmt(b.start)} – ${_fmt(b.end)}',
                          style: barberText(13, weight: FontWeight.w700)),
                    ),
                    IconButton(
                      tooltip: 'Remove break',
                      icon: const Icon(Icons.close, size: 18, color: BarberColors.muted),
                      onPressed: () => setState(() => breaks.remove(b)),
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
                _primaryButton('Add break', _addBreak),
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
            for (final d in daysOff)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    const Icon(Icons.event_busy_outlined, size: 18, color: BarberColors.red),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text('${d.day} ${_months[d.month - 1]} ${d.year} · day off',
                          style: barberText(13, weight: FontWeight.w700)),
                    ),
                    TextButton(
                      onPressed: () => setState(() => daysOff.remove(d)),
                      child: Text('Remove', style: barberText(12.5, weight: FontWeight.w800, color: BarberColors.green)),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
