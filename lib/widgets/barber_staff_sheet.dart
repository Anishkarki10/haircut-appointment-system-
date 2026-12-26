// Add or edit one barber: their name, weekly days off and dates off.
// Opened from Profile → Barbers.
import 'package:flutter/material.dart';

import '../constants/barber_theme.dart';
import '../model/barber_schedule_model.dart';
import '../utils/barber_date_format.dart';
import '../utils/shared/app_validators.dart';
import 'barber_button.dart';

// What the owner chose: the barber to save, or remove = true.
class BarberStaffResult {
  const BarberStaffResult({this.barber, this.remove = false});
  final SalonBarber? barber;
  final bool remove;
}

class BarberStaffSheet extends StatefulWidget {
  const BarberStaffSheet({super.key, required this.chair, this.barber, required this.takenNames});

  final int chair; // the chair a new barber gets
  final SalonBarber? barber; // null when adding
  final List<String> takenNames; // the other barbers' names

  static Future<BarberStaffResult?> show(BuildContext context,
      {required int chair, SalonBarber? barber, required List<String> takenNames}) {
    return showModalBottomSheet<BarberStaffResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (_) => BarberStaffSheet(chair: chair, barber: barber, takenNames: takenNames),
    );
  }

  @override
  State<BarberStaffSheet> createState() => _BarberStaffSheetState();
}

class _BarberStaffSheetState extends State<BarberStaffSheet> {
  final formKey = GlobalKey<FormState>();
  late final nameController = TextEditingController(text: widget.barber?.name ?? '');
  late final Set<String> offDays = {...?widget.barber?.offDays};
  late final List<String> offDates = [..._upcoming(widget.barber?.offDates ?? const [])];

  static const _short = {'mon': 'Mon', 'tue': 'Tue', 'wed': 'Wed', 'thu': 'Thu', 'fri': 'Fri', 'sat': 'Sat', 'sun': 'Sun'};

  // Today in Nepal, as a plain date.
  static DateTime get _today {
    final t = DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 45));
    return DateTime(t.year, t.month, t.day);
  }

  // Past dates off are dropped, so the list never fills up.
  static List<String> _upcoming(List<String> dates) {
    final today = BarberScheduleModel.dateKey(_today);
    return [for (final d in dates) if (d.compareTo(today) >= 0) d]..sort();
  }

  @override
  void dispose() {
    nameController.dispose();
    super.dispose();
  }

  Future<void> _addDate() async {
    if (offDates.length >= SalonBarber.maxOffDates) return;
    final today = _today;
    final picked = await showDatePicker(
      context: context,
      initialDate: today.add(const Duration(days: 1)),
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
      helpText: 'Choose a day off',
    );
    if (picked == null || !mounted) return;
    final key = BarberScheduleModel.dateKey(picked);
    if (offDates.contains(key)) return;
    setState(() => offDates
      ..add(key)
      ..sort());
  }

  void _save() {
    if (!(formKey.currentState?.validate() ?? false)) return;
    Navigator.pop(
      context,
      BarberStaffResult(
        barber: SalonBarber(
          chair: widget.barber?.chair ?? widget.chair,
          name: nameController.text.trim().replaceAll(RegExp(r'\s+'), ' '),
          offDays: BarberScheduleModel.weekdayKeys.where(offDays.contains).toList(),
          offDates: List.of(offDates),
        ),
      ),
    );
  }

  // Section label, the same as in the walk-in sheet.
  Widget _label(String text) => Text(text, style: barberText(13, weight: FontWeight.w700));

  // One weekday as a square toggle. Red means that day is off.
  Widget _dayButton(String day) {
    final off = offDays.contains(day);
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2.5),
        child: Tooltip(
          message: '${BarberScheduleModel.weekdayNames[day]} off',
          child: Semantics(
            button: true,
            selected: off,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => setState(() => off ? offDays.remove(day) : offDays.add(day)),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: off ? BarberColors.red : BarberColors.soft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(_short[day]!,
                      style: barberText(12.5, weight: FontWeight.w600, color: off ? Colors.white : BarberColors.ink)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.barber != null;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(color: BarberColors.line, borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const SizedBox(height: 14),
                Text('BARBER', style: barberText(11, weight: FontWeight.w600, color: BarberColors.green, spacing: 1.2)),
                const SizedBox(height: 4),
                Text(editing ? 'Edit barber' : 'Add a barber', style: barberText(20, weight: FontWeight.w700, spacing: -0.3)),
                const SizedBox(height: 4),
                Text('Customers see this name when they choose who cuts their hair.',
                    style: barberText(12.5, color: BarberColors.muted, height: 1.4)),
                const SizedBox(height: 16),
                _label('Name'),
                const SizedBox(height: 8),
                TextFormField(
                  key: const Key('barber-name'),
                  controller: nameController,
                  autofocus: !editing,
                  maxLength: SalonBarber.maxName,
                  textCapitalization: TextCapitalization.words,
                  validator: (v) => AppValidators.barberName(v, taken: widget.takenNames),
                  style: barberText(14.5, weight: FontWeight.w600),
                  decoration: InputDecoration(
                    hintText: 'e.g. Ram',
                    hintStyle: barberText(14, color: BarberColors.muted),
                    prefixIcon: const Icon(Icons.person_outline, size: 19, color: BarberColors.muted),
                    counterText: '',
                    filled: true,
                    fillColor: BarberColors.soft,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 16),
                _label('Days off every week'),
                const SizedBox(height: 8),
                Row(children: [for (final day in BarberScheduleModel.weekdayKeys) _dayButton(day)]),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: _label('Dates off')),
                    TextButton.icon(
                      onPressed: offDates.length >= SalonBarber.maxOffDates ? null : _addDate,
                      icon: const Icon(Icons.add, size: 18, color: BarberColors.green),
                      label: Text('Add date', style: barberText(13, weight: FontWeight.w700, color: BarberColors.green)),
                    ),
                  ],
                ),
                if (offDates.isEmpty)
                  Text('None. Add holidays or sick days here.', style: barberText(12.5, color: BarberColors.muted))
                else
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final d in offDates)
                        InputChip(
                          label: Text(formatLongDate(DateTime.parse(d)), style: barberText(12.5, weight: FontWeight.w600)),
                          avatar: const Icon(Icons.event_busy_outlined, size: 16, color: BarberColors.red),
                          backgroundColor: BarberColors.soft,
                          side: BorderSide.none,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          deleteButtonTooltipMessage: 'Remove this date',
                          onDeleted: () => setState(() => offDates.remove(d)),
                        ),
                    ],
                  ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    if (editing) ...[
                      Expanded(
                        child: BarberButton(
                          label: 'Remove',
                          icon: Icons.person_remove_outlined,
                          variant: BarberButtonVariant.secondary,
                          expand: true,
                          onPressed: () => Navigator.pop(context, const BarberStaffResult(remove: true)),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: BarberButton(
                        label: editing ? 'Save' : 'Add barber',
                        icon: Icons.check,
                        expand: true,
                        onPressed: _save,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
