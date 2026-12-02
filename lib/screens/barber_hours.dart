import 'package:flutter/material.dart';

import '../constants/barber_theme.dart';
import '../widgets/barber_brand_header.dart';
import '../widgets/barber_button.dart';
import '../widgets/barber_heading.dart';
import '../widgets/barber_switch.dart';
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

const _months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

String _fmt(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

class _BarberHoursScreenState extends State<BarberHoursScreen> {
  final days = [
    for (final d in ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'])
      _DayHours(d, const TimeOfDay(hour: 9, minute: 0), const TimeOfDay(hour: 18, minute: 0)),
    _DayHours('Saturday', const TimeOfDay(hour: 10, minute: 0), const TimeOfDay(hour: 16, minute: 0)),
    _DayHours('Sunday', null, null),
  ];
  DateTime? dayOff;

  Future<void> _editDay(_DayHours d) async {
    final result = await showModalBottomSheet<_DayHours>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditDaySheet(day: d),
    );
    if (result == null || !mounted) return;
    setState(() {
      d.open = result.open;
      d.close = result.close;
    });
    showBarberToast(context, '${d.day} updated');
  }

  Future<void> _toggleDayOff() async {
    if (dayOff != null) {
      setState(() => dayOff = null);
      showBarberToast(context, 'Day off removed');
      return;
    }
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      initialDate: now.add(const Duration(days: 1)),
      helpText: 'Block a day off',
    );
    if (picked == null || !mounted) return;
    setState(() => dayOff = picked);
    showBarberToast(context, '${picked.day} ${_months[picked.month - 1]} blocked');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BarberColors.paper,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 40),
          children: [
            const BarberBrandHeader(),
            const BarberHeading(
              eyebrow: 'AVAILABILITY',
              title: 'Weekly hours',
              copy: 'Customers only see times inside these hours.',
            ),

            // hours-list
            for (final d in days)
              BarberSettingsRow(
                title: d.day,
                subtitle: d.isClosed ? 'Closed' : '${_fmt(d.open!)} – ${_fmt(d.close!)}',
                trailing: BarberButton(
                  label: d.isClosed ? 'Add' : 'Edit',
                  variant: BarberButtonVariant.quiet,
                  onPressed: () => _editDay(d),
                ),
              ),

            // day-off card
            const SizedBox(height: 20),
            Material(
              color: BarberColors.cream,
              borderRadius: BorderRadius.circular(15),
              child: InkWell(
                borderRadius: BorderRadius.circular(15),
                onTap: _toggleDayOff,
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_month_outlined, size: 22, color: BarberColors.green),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              dayOff == null ? 'Block a day off' : '${dayOff!.day} ${_months[dayOff!.month - 1]} blocked',
                              style: barberText(14, weight: FontWeight.w800),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              dayOff == null ? 'Holiday, training or personal time' : 'Customers cannot book this day · tap to remove',
                              style: barberText(12, color: BarberColors.muted),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: BarberColors.muted),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Sheet to open/close a day and pick its start and end times.
class _EditDaySheet extends StatefulWidget {
  const _EditDaySheet({required this.day});
  final _DayHours day;

  @override
  State<_EditDaySheet> createState() => _EditDaySheetState();
}

class _EditDaySheetState extends State<_EditDaySheet> {
  late bool open = !widget.day.isClosed;
  late TimeOfDay start = widget.day.open ?? const TimeOfDay(hour: 9, minute: 0);
  late TimeOfDay end = widget.day.close ?? const TimeOfDay(hour: 18, minute: 0);

  bool get _valid => !open || (end.hour * 60 + end.minute) > (start.hour * 60 + start.minute);

  Future<void> _pick(bool isStart) async {
    final t = await showTimePicker(context: context, initialTime: isStart ? start : end);
    if (t == null) return;
    setState(() {
      if (isStart) {
        start = t;
      } else {
        end = t;
      }
    });
  }

  Widget _timeBox(String label, TimeOfDay t, bool isStart) => Expanded(
    child: Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(13),
        side: const BorderSide(color: BarberColors.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: () => _pick(isStart),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: barberText(11, weight: FontWeight.w800, color: BarberColors.muted, spacing: 1)),
              const SizedBox(height: 4),
              Text(_fmt(t), style: barberText(20, weight: FontWeight.w800)),
            ],
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.fromLTRB(21, 25, 21, 18),
      decoration: BoxDecoration(color: BarberColors.paper, borderRadius: BorderRadius.circular(23)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BarberHeading(eyebrow: 'EDIT HOURS', title: widget.day.day),
          BarberSettingsRow(
            title: 'Open this day',
            subtitle: open ? 'Customers can book' : 'Closed for bookings',
            trailing: BarberSwitch(value: open, onChanged: (v) => setState(() => open = v)),
          ),
          if (open) ...[
            const SizedBox(height: 16),
            Row(children: [_timeBox('OPENS', start, true), const SizedBox(width: 10), _timeBox('CLOSES', end, false)]),
            if (!_valid)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('Closing time must be after opening time.', style: barberText(12, color: BarberColors.red)),
              ),
          ],
          const SizedBox(height: 20),
          BarberButton(
            label: 'Save hours',
            expand: true,
            onPressed: _valid
                ? () => Navigator.pop(context, _DayHours(widget.day.day, open ? start : null, open ? end : null))
                : null,
          ),
        ],
      ),
    );
  }
}
