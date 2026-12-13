import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/service_catalog.dart';
import '../model/barber_schedule_model.dart';
import '../model/customer_booking_slot.dart';
import '../repo/customer_availability_repo.dart';
import '../widgets/app_logo.dart';
import '../widgets/primary_button.dart';
import '../widgets/shop_model.dart';

class CustomerBookingTimeScreen extends StatefulWidget {
  const CustomerBookingTimeScreen({super.key, required this.barbers,
    required this.serviceIds, required this.totalMinutes, required this.totalPrice});

  final List<ShopModel> barbers;
  final List<String> serviceIds;
  final int totalMinutes;
  final int totalPrice;

  @override
  State<CustomerBookingTimeScreen> createState() => _CustomerBookingTimeScreenState();
}

class _CustomerBookingTimeScreenState extends State<CustomerBookingTimeScreen> {
  final repo = CustomerAvailabilityRepo();
  DateTime date = nepalToday();
  List<CustomerBookingSlot> slots = [];
  CustomerBookingSlot? selected;
  bool loading = true;
  String? error;
  int loadId = 0;

  @override
  void initState() {
    super.initState();
    loadSlots();
  }

  // Ignore older requests if the customer changes the date quickly.
  Future<void> loadSlots({DateTime? newDate}) async {
    final id = ++loadId;
    setState(() {
      if (newDate != null) date = bookingDay(newDate);
      selected = null;
      loading = true;
      error = null;
      slots = [];
    });
    try {
      final results = await repo.getSlots(barbers: widget.barbers,
          serviceIds: widget.serviceIds, serviceMinutes: widget.totalMinutes, date: date);
      if (!mounted || id != loadId) return;
      setState(() => slots = results);
    } catch (e) {
      debugPrint('Booking availability: $e');
      if (mounted && id == loadId) {
        setState(() => error = 'Could not check availability. Please try again.');
      }
    } finally {
      if (mounted && id == loadId) setState(() => loading = false);
    }
  }

  Future<void> pickDate() async {
    final today = nepalToday();
    final last = today.add(const Duration(days: bookingHorizonDays));
    // Material date picker expects calendar dates, not an instant in Nepal.
    DateTime local(DateTime d) => DateTime(d.year, d.month, d.day);
    final result = await showDatePicker(context: context,
        initialDate: local(date.isBefore(today) ? today : date),
        firstDate: local(today), lastDate: local(last),
        currentDate: local(today),
        builder: (context, child) => Theme(
            data: Theme.of(context).copyWith(colorScheme: ColorScheme.fromSeed(
                seedColor: AppColors.primary)), child: child!));
    if (!mounted || result == null) return;
    await loadSlots(newDate: result);
  }

  String timeLabel(int minute) {
    final h = minute ~/ 60;
    final m = (minute % 60).toString().padLeft(2, '0');
    final hour = h % 12 == 0 ? 12 : h % 12;
    return '$hour:$m ${h % 24 < 12 ? 'AM' : 'PM'}';
  }

  String barberLabel(ShopModel b) => b.barberName.trim().isEmpty ? b.name : b.barberName;

  Widget panel(Widget child) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: AppColors.surface,
        border: Border.all(color: AppColors.border), borderRadius: BorderRadius.circular(18)),
    child: child,
  );

  Widget dateChip(DateTime day) {
    final active = bookingDay(day) == date;
    return Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(
      label: Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Column(
        mainAxisSize: MainAxisSize.min, children: [
        Text(const ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'][day.weekday - 1]),
        const SizedBox(height: 4), Text('${day.day}', style: const TextStyle(fontWeight: FontWeight.w700)),
      ],
      )),
      showCheckmark: false, selected: active,
      selectedColor: AppColors.primary, backgroundColor: AppColors.surface,
      labelStyle: TextStyle(color: active ? Colors.white : AppColors.text),
      side: BorderSide(color: active ? AppColors.primary : AppColors.border),
      onSelected: (_) => loadSlots(newDate: day),
    ));
  }

  Widget slotTile(CustomerBookingSlot slot) {
    final active = selected == slot;
    return Padding(padding: const EdgeInsets.only(bottom: 8), child: Material(
      color: active ? AppColors.selected : AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: active ? AppColors.primary : AppColors.border)),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        title: Text('${timeLabel(slot.startMinute)} – ${timeLabel(slot.endMinute)}',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.text)),
        subtitle: Text('${barberLabel(slot.barber)} · ${slot.barber.name}',
            style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
        trailing: Icon(active ? Icons.check_circle : Icons.radio_button_unchecked,
            color: active ? AppColors.primary : AppColors.secondary),
        onTap: () => setState(() => selected = slot),
      ),
    ));
  }

  // US23 only checks and selects the time. US24 will implement confirmation.
  Future<void> reviewSlot() async {
    final chosen = selected;
    if (chosen == null) return;
    final draft = CustomerSlotDraft(slot: chosen, serviceIds: widget.serviceIds);
    final id = ++loadId;
    setState(() => loading = true);
    try {
      final fresh = await repo.getSlots(barbers: [chosen.barber], serviceIds: draft.serviceIds,
          serviceMinutes: draft.minutes, date: chosen.date);
      if (!mounted || id != loadId) return;
      CustomerBookingSlot? match;
      for (final slot in fresh) {
        if (slot.startMinute == chosen.startMinute) { match = slot; break; }
      }
      if (match == null) {
        await loadSlots();
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('That time is no longer available. Choose another slot.')));
        return;
      }
      final checked = match;
      setState(() => loading = false);
      await showModalBottomSheet<void>(context: context, showDragHandle: true,
          isScrollControlled: true, backgroundColor: AppColors.background,
          builder: (sheetContext) => SafeArea(top: false, child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), child: Column(
            mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Selected appointment', style: TextStyle(fontSize: 21,
                  fontWeight: FontWeight.w700, color: AppColors.text)),
              const SizedBox(height: 14),
              Text('${barberLabel(checked.barber)} · ${checked.barber.name}'),
              Text('${BarberScheduleModel.dateKey(checked.date)} · ${timeLabel(checked.startMinute)} – ${timeLabel(checked.endMinute)} (NPT)'),
              const Divider(),
              for (final service in draft.services) ListTile(contentPadding: EdgeInsets.zero,
                  dense: true, title: Text(service.name), subtitle: Text('${service.minutes} min'),
                  trailing: Text(formatRupees(service.price))),
              Text('${formatRupees(draft.price)} · ${draft.minutes} min',
                  style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: AppColors.primary)),
              const SizedBox(height: 12),
              Text('Reserved duration at confirmation: ${reservedMinutesFor(draft.minutes)} min.'),
              const SizedBox(height: 8),
              const Text('No appointment has been reserved. Booking confirmation will be connected in US24.',
                  style: TextStyle(color: AppColors.secondary)),
              const SizedBox(height: 16),
              PrimaryButton(label: 'Done', onPressed: () => Navigator.pop(sheetContext)),
            ],
          ),
          )));
    } catch (e) {
      if (mounted && id == loadId) {
        setState(() { error = 'Could not recheck the selected time. Please retry.'; selected = null; });
      }
    } finally {
      if (mounted && id == loadId) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = nepalToday();
    return Scaffold(backgroundColor: AppColors.background,
      appBar: AppBar(backgroundColor: AppColors.background, surfaceTintColor: Colors.transparent,
          centerTitle: true, foregroundColor: AppColors.text,
          title: const AppLogo(size: 34, showText: false),
          actions: [IconButton(tooltip: 'Refresh availability', onPressed: loading ? null : () => loadSlots(),
              icon: const Icon(Icons.refresh, color: AppColors.primary))]),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 12, 18, 24), children: [
        const Text('STEP 2 OF 3', style: TextStyle(color: AppColors.primary, fontSize: 11,
            letterSpacing: 1.4, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        const Text('Choose date & time', style: TextStyle(color: AppColors.text, fontSize: 26,
            fontWeight: FontWeight.w700, letterSpacing: -0.6)),
        const SizedBox(height: 6),
        const Text('Available times follow the barber’s saved schedule. All times are Nepal time.',
            style: TextStyle(color: AppColors.secondary, fontSize: 13)),
        const SizedBox(height: 18),
        panel(Row(children: [
          const Icon(Icons.calendar_month_outlined, color: AppColors.primary), const SizedBox(width: 12),
          Expanded(child: Text(BarberScheduleModel.dateKey(date), style: const TextStyle(fontWeight: FontWeight.w600))),
          TextButton(onPressed: pickDate, child: const Text('Calendar')),
        ])),
        const SizedBox(height: 12),
        SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          for (int i = 0; i < 7; i++) dateChip(today.add(Duration(days: i))),
        ])),
        const SizedBox(height: 18),
        panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${widget.totalMinutes} min of services · ${formatRupees(widget.totalPrice)}',
              style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.text)),
          const SizedBox(height: 4),
          Text('${reservedMinutesFor(widget.totalMinutes)} min reserved on confirmation (30-minute blocks)',
              style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
        ])),
        const SizedBox(height: 20),
        Text('Available times${loading || error != null ? '' : ' · ${slots.length}'}',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.text)),
        const SizedBox(height: 12),
        if (loading) const Center(child: CircularProgressIndicator(color: AppColors.primary))
        else if (error != null) panel(Column(children: [Text(error!),
          TextButton(onPressed: () => loadSlots(), child: const Text('Retry'))]))
        else if (slots.isEmpty) panel(const Text('No available times. The barber may be closed, fully booked, or have no saved hours. Try another date or barber.',
              style: TextStyle(color: AppColors.secondary)))
          else for (final slot in slots) slotTile(slot),
      ]),
      bottomNavigationBar: SafeArea(top: false, child: Container(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
        decoration: const BoxDecoration(color: AppColors.surface, border: Border(top: BorderSide(color: AppColors.border))),
        child: PrimaryButton(label: 'Review time', icon: Icons.arrow_forward_rounded,
            onPressed: !loading && error == null && selected != null ? reviewSlot : null),
      )),
    );
  }
}