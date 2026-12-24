import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../constants/shared/app_colors.dart';
import '../../constants/shared/service_catalog.dart';
import '../../model/barber_schedule_model.dart';
import '../../model/shared/booking_slot.dart';
import '../../model/shared/appointment.dart';
import '../../repo/shared/availability_repo.dart';
import '../../widgets/shared/app_logo.dart';
import '../../widgets/shared/primary_button.dart';
import '../../model/shared/shop_model.dart';
import 'customer_booking_confirmation_screen.dart';

class CustomerBookingTimeScreen extends StatefulWidget {
  const CustomerBookingTimeScreen({super.key, required this.barbers,
    required this.serviceIds, required this.totalMinutes, required this.totalPrice, this.editing});

  final CustomerAppointment? editing;
  final List<ShopModel> barbers;
  final List<String> serviceIds;
  final int totalMinutes;
  final int totalPrice;

  @override
  State<CustomerBookingTimeScreen> createState() => _CustomerBookingTimeScreenState();
}

class _CustomerBookingTimeScreenState extends State<CustomerBookingTimeScreen> with WidgetsBindingObserver {
  final repo = CustomerAvailabilityRepo();
  DateTime date = nepalToday();
  List<CustomerBookingSlot> slots = [];
  CustomerBookingSlot? selected;
  bool loading = true;
  String? error;
  int loadId = 0;
  Timer? refreshTimer;
  bool refreshing = false;
  bool foreground = true;
  // The salon's named barbers (only when booking one salon) and the one the
  // customer picked. null = any free barber.
  List<SalonBarber> team = [];
  SalonBarber? chosenBarber;

  @override
  void dispose() {
    refreshTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    foreground = state == AppLifecycleState.resumed;
    if (foreground) unawaited(refreshSlots());
  }

  String? menuError(List<CustomerBookingSlot> times) {
    // A confirmed move keeps its booked duration even after a menu change.
    if (bookedMinutes != null) return null;
    final checked = <String>{};
    for (final time in times) {
      if (!checked.add(time.barber.placeId)) continue;
      final draft = CustomerSlotDraft(slot: time, serviceIds: widget.serviceIds);
      if (!draft.valid) {
        return 'The service menu changed. Go back and review your services.';
      }
    }
    return null;
  }

  Future<void> refreshSlots({bool returning = false}) async {
    if (!mounted || !foreground || loading || error != null || (refreshing && !returning) ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    if (date.isBefore(nepalToday())) {
      await loadSlots(newDate: nepalToday());
      return;
    }
    refreshing = true;
    if (returning) setState(() => loading = true);
    final id = ++loadId;
    try {
      final fresh = await repo.getSlots(barbers: widget.barbers,
          serviceIds: widget.serviceIds, serviceMinutes: widget.totalMinutes,
          date: date, editing: widget.editing, chosen: chosenBarber);
      if (!mounted || id != loadId) return;
      final problem = menuError(fresh);
      if (problem != null) {
        setState(() { error = problem; slots = []; selected = null; });
        return;
      }
      final previous = selected;
      final now = DateTime.now();
      setState(() {
        error = null;
        slots = fresh.where((slot) => slot.startTime.isAfter(now)).toList();
        selected = null;
        for (final slot in slots) {
          if (previous != null && slot.barber.placeId == previous.barber.placeId &&
              slot.startMinute == previous.startMinute) {
            if (slotPrice(previous) == slotPrice(slot)) selected = slot;
            break;
          }
        }
      });
      if (previous != null && selected == null && ModalRoute.of(context)?.isCurrent == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Availability or pricing changed. Check the times and select again.')),
        );
      }
    } catch (_) {
      if (mounted && id == loadId) {
        setState(() {
          selected = null;
          slots = [];
          error = 'Could not refresh available times. Please retry.';
        });
      }
    } finally {
      refreshing = false;
      if (mounted && returning && id == loadId) setState(() => loading = false);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    refreshTimer = Timer.periodic(const Duration(minutes: 1), (_) => refreshSlots());
    loadSlots(reloadTeam: true);
  }

  bool teamReady = false;
  bool restoreChoice = true;

  Future<void> loadTeam(int id) async {
    if (widget.barbers.length != 1) return;
    final shop = widget.barbers.single;
    final members = await repo.getBarbers(shop.placeId);
    if (!mounted || id != loadId) return;
    team = members;
    final original = widget.editing;
    if (restoreChoice && original != null && original.barberId == shop.placeId) {
      for (final member in members) {
        if (member.chair == original.chair && member.name == original.assignedBarberName) {
          chosenBarber = member;
          break;
        }
      }
      if (chosenBarber == null && (original.assignedBarberName ?? '').isNotEmpty) {
        error = 'Your previous barber is no longer listed. Choose a barber or retry for any free barber.';
      }
    }
    restoreChoice = false;
    teamReady = true;
    final choice = chosenBarber;
    if (choice != null && !members.any((m) => m.chair == choice.chair && m.name == choice.name)) {
      chosenBarber = null;
      error = 'The team changed. Check the barber options and retry.';
    }
  }

  void chooseBarber(SalonBarber? barber) {
    if (barber?.chair == chosenBarber?.chair) return;
    setState(() => chosenBarber = barber);
    loadSlots();
  }

  // "Any barber" plus one chip per named barber.
  Widget barberChips() {
    Widget chip(String label, SalonBarber? barber) {
      final active = chosenBarber?.chair == barber?.chair;
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          avatar: barber == null
              ? Icon(Icons.groups_outlined, size: 18, color: active ? Colors.white : AppColors.primary)
              : null,
          showCheckmark: false,
          selected: active,
          selectedColor: AppColors.primary,
          backgroundColor: AppColors.selected,
          labelStyle: TextStyle(color: active ? Colors.white : AppColors.text, fontWeight: FontWeight.w600),
          side: BorderSide(color: active ? AppColors.primary : AppColors.border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          onSelected: (_) => chooseBarber(barber),
        ),
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Choose a barber', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.text)),
      const SizedBox(height: 4),
      const Text('Pick who cuts your hair, or take the first free barber.',
          style: TextStyle(fontSize: 12, color: AppColors.secondary)),
      const SizedBox(height: 10),
      SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
        chip('Any barber', null),
        for (final b in team) chip(b.name, b),
      ])),
      const SizedBox(height: 18),
    ]);
  }

  // Ignore older requests if the customer changes the date quickly.
  Future<void> loadSlots({DateTime? newDate, bool reloadTeam = false}) async {
    final id = ++loadId;
    setState(() {
      if (newDate != null) date = bookingDay(newDate);
      selected = null;
      loading = true;
      error = null;
      slots = [];
    });
    try {
      if (widget.barbers.length == 1 && (reloadTeam || !teamReady)) {
        teamReady = false;
        await loadTeam(id);
        if (!mounted || id != loadId || error != null) return;
      }
      final results = await repo.getSlots(barbers: widget.barbers,
          serviceIds: widget.serviceIds, serviceMinutes: widget.totalMinutes, date: date, editing: widget.editing,
          chosen: chosenBarber);
      if (!mounted || id != loadId) return;
      final now = DateTime.now();
      final problem = menuError(results);
      setState(() {
        error = problem;
        slots = problem == null
            ? results.where((slot) => slot.startTime.isAfter(now)).toList()
            : [];
      });
    } catch (e) {
      debugPrint('Booking availability: $e');
      if (mounted && id == loadId) {
        setState(() => error = widget.barbers.length == 1 && !teamReady
            ? 'Could not load the barber list. Check your connection and retry.'
            : 'Could not check availability. Please try again.');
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

  // Moving a confirmed booking keeps the length it was booked at.
  int? get bookedMinutes {
    final editing = widget.editing;
    return editing == null || editing.status == 'pending' ? null : editing.durationMinutes;
  }

  // What the customer pays for this time: the salon's own prices. Moving a
  // confirmed booking keeps the price it was booked at.
  int slotPrice(CustomerBookingSlot slot) {
    final editing = widget.editing;
    if (editing != null && editing.status != 'pending') return editing.price;
    return CustomerSlotDraft(slot: slot, serviceIds: widget.serviceIds).price;
  }

  // Price line above the times: the chosen time's price, or "From" when the
  // listed salons charge different amounts.
  String get priceLabel {
    final chosen = selected;
    if (chosen != null) return formatRupees(slotPrice(chosen));
    final prices = {for (final slot in slots) slotPrice(slot)};
    if (prices.isEmpty) return formatRupees(widget.totalPrice);
    final lowest = prices.reduce((a, b) => a < b ? a : b);
    return prices.length > 1 ? 'From ${formatRupees(lowest)}' : formatRupees(lowest);
  }

  // The chosen time's length at its salon; "From" the shortest while
  // salons with different times are listed.
  String get minutesLabel {
    final chosen = selected;
    if (chosen != null) return '${chosen.serviceMinutes} min';
    final all = {for (final slot in slots) slot.serviceMinutes};
    if (all.isEmpty) return '${widget.totalMinutes} min';
    final shortest = all.reduce((a, b) => a < b ? a : b);
    return all.length > 1 ? 'From $shortest min' : '$shortest min';
  }

  Widget panel(Widget child) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.surface, AppColors.selected],
      ),
      border: Border.all(color: AppColors.border),
      borderRadius: BorderRadius.circular(18),
    ),
    child: child,
  );

  Widget dateChip(DateTime day) {
    final active = bookingDay(day) == date;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][day.weekday - 1]),
              const SizedBox(height: 4),
              Text('${day.day}', style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
          ),
        ),
        showCheckmark: false,
        selected: active,
        selectedColor: AppColors.primary,
        backgroundColor: AppColors.selected,
        labelStyle: TextStyle(color: active ? Colors.white : AppColors.text),
        side: BorderSide(color: active ? AppColors.primary : AppColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        onSelected: (_) => loadSlots(newDate: day),
      ),
    );
  }

  Widget capacityLabel(CustomerBookingSlot slot) {
    final lastPlace = slot.freeChairs == 1;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: lastPlace ? const Color(0xFFFFF1DB) : AppColors.avatar,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        lastPlace ? '1 place left' : '${slot.freeChairs} places left',
        style: TextStyle(
          color: lastPlace ? const Color(0xFF9B641F) : AppColors.primary,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget slotTile(CustomerBookingSlot slot) {
    final active = selected == slot;
    final radius = BorderRadius.circular(16);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.surface,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: active
                  ? const [Color(0xFFF6FAF7), Color(0xFFDCEBE1)]
                  : const [AppColors.surface, AppColors.selected],
            ),
            borderRadius: radius,
            border: Border.all(color: active ? AppColors.primary : AppColors.border),
          ),
          child: Semantics(
            selected: active,
            button: true,
            child: InkWell(
              onTap: () => setState(() => selected = slot),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: active ? AppColors.primary : AppColors.avatar,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.access_time_rounded,
                          size: 20, color: active ? Colors.white : AppColors.primary),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${timeLabel(slot.startMinute)} – ${timeLabel(slot.endMinute)}',
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600,
                                  color: AppColors.text)),
                          const SizedBox(height: 4),
                          Text(slot.chosenBarber != null
                              ? 'with ${slot.chosenBarber!.name} · ${slot.barber.name}'
                              : slot.namedTeam ? 'Any free barber · ${slot.barber.name}'
                              : '${barberLabel(slot.barber)} · ${slot.barber.name}',
                              style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
                          if (slot.totalChairs > 1) ...[
                            const SizedBox(height: 6),
                            capacityLabel(slot),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(formatRupees(slotPrice(slot)),
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary)),
                    const SizedBox(width: 8),
                    Icon(active ? Icons.check_circle : Icons.radio_button_unchecked,
                        size: 22, color: active ? AppColors.primary : AppColors.secondary),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget skeletonBlock(double height, {double? width}) => Container(
    height: height,
    width: width,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(8),
    ),
  );

  Widget loadingSlots() => Semantics(
    label: 'Loading available appointment times',
    child: ExcludeSemantics(
      child: Column(
        children: [
          for (int i = 0; i < 4; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: panel(Shimmer.fromColors(
                baseColor: Colors.grey.shade300,
                highlightColor: Colors.grey.shade100,
                child: Row(
                  children: [
                    skeletonBlock(38, width: 38),
                    const SizedBox(width: 10),
                    Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        skeletonBlock(12),
                        const SizedBox(height: 8),
                        FractionallySizedBox(widthFactor: 0.65, child: skeletonBlock(10)),
                      ],
                    )),
                    const SizedBox(width: 8),
                    skeletonBlock(22, width: 22),
                  ],
                ),
              )),
            ),
        ],
      ),
    ),
  );

  // Group only real available times, keeping their original order.
  String timeGroup(int minute) {
    if (minute < 12 * 60) return 'Morning';
    if (minute < 17 * 60) return 'Afternoon';
    return 'Evening';
  }

  List<Widget> groupedSlots() {
    final children = <Widget>[];
    String? previousGroup;
    for (final slot in slots) {
      final group = timeGroup(slot.startMinute);
      if (group != previousGroup) {
        children.add(Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 8),
          child: Text(group, style: const TextStyle(
            color: AppColors.secondary, fontSize: 13, fontWeight: FontWeight.w600,
          )),
        ));
        previousGroup = group;
      }
      children.add(slotTile(slot));
    }
    return children;
  }

  // Recheck the selected time before opening the final confirmation screen.
  Future<void> reviewSlot() async {
    final chosen = selected;
    if (chosen == null || loading) return;
    if (!chosen.startTime.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('That time has passed. Select another time.')),
      );
      await loadSlots(newDate: date.isBefore(nepalToday()) ? nepalToday() : date);
      return;
    }
    final draft = CustomerSlotDraft(slot: chosen, serviceIds: widget.serviceIds, bookedMinutes: bookedMinutes);
    final id = ++loadId;
    setState(() => loading = true);
    try {
      final fresh = await repo.getSlots(barbers: [chosen.barber], serviceIds: draft.serviceIds,
          serviceMinutes: draft.minutes, date: chosen.date, editing: widget.editing,
          chosen: chosen.chosenBarber);
      if (!mounted || id != loadId) return;
      CustomerBookingSlot? match;
      for (final slot in fresh) {
        if (slot.startMinute == chosen.startMinute && slot.startTime.isAfter(DateTime.now())) {
          match = slot;
          break;
        }
      }
      if (match == null) {
        await loadSlots(reloadTeam: true);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('That time is no longer available. Choose another slot.')),
          );
        }
        return;
      }
      final checked = match;
      final problem = menuError([checked]);
      if (problem != null) {
        setState(() { error = problem; selected = null; slots = []; });
        return;
      }
      if (slotPrice(checked) != slotPrice(chosen)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('The price changed. Check the new price and select again.')),
        );
        await loadSlots();
        return;
      }
      setState(() => loading = false);
      final confirmed = await Navigator.push<bool>(context, MaterialPageRoute(
        builder: (_) => CustomerBookingConfirmationScreen(
          draft: CustomerSlotDraft(slot: checked, serviceIds: draft.serviceIds, bookedMinutes: bookedMinutes),
          editing: widget.editing,
        ),
      ));
      if (!mounted) return;
      if (confirmed == true) {
        Navigator.pop(context, true);
        return;
      }
      // Reconcile with the latest list before enabling Continue again.
      await refreshSlots(returning: true);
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
    final media = MediaQuery.of(context);
    final scrollActions = media.viewInsets.bottom > 0 ||
        media.size.height - media.padding.vertical < 520 ||
        media.textScaler.scale(14) > 20;
    final actions = SafeArea(top: false, child: Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.surface, AppColors.selected],
        ),
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: PrimaryButton(label: loading && selected != null
          ? 'Checking selected time…' : 'Continue to review', icon: Icons.arrow_forward_rounded,
          onPressed: !loading && error == null && selected != null ? reviewSlot : null),
    ));
    return Scaffold(backgroundColor: AppColors.background,
      appBar: AppBar(backgroundColor: AppColors.background, surfaceTintColor: Colors.transparent,
          centerTitle: true, foregroundColor: AppColors.text,
          title: const AppLogo(size: 34, showText: false),
          actions: [IconButton(tooltip: 'Refresh availability', onPressed: loading ? null : () => loadSlots(reloadTeam: true),
              icon: const Icon(Icons.refresh, color: AppColors.primary))]),
      body: ListView(keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: const EdgeInsets.fromLTRB(18, 12, 18, 24), children: [
        const Text('STEP 2 OF 3', style: TextStyle(color: AppColors.primary, fontSize: 11,
            letterSpacing: 1.4, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        const Text('Choose date & time', style: TextStyle(color: AppColors.text, fontSize: 26,
            fontWeight: FontWeight.w700, letterSpacing: -0.6)),
        const SizedBox(height: 6),
        const Text('Available times follow the barber’s saved schedule. All times are Nepal time.',
            style: TextStyle(color: AppColors.secondary, fontSize: 13)),
        const SizedBox(height: 18),
        panel(Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 4,
          children: [
            Wrap(spacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
              const Icon(Icons.calendar_month_outlined, color: AppColors.primary),
              Text(BarberScheduleModel.dateKey(date),
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            ]),
            TextButton(onPressed: pickDate, child: const Text('Calendar')),
          ],
        )),
        const SizedBox(height: 12),
        SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          for (int i = 0; i < 7; i++) dateChip(today.add(Duration(days: i))),
        ])),
        const SizedBox(height: 18),
        panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('$minutesLabel of services · $priceLabel',
              style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.text)),
          const SizedBox(height: 4),
          Text('${reservedMinutesFor(selected?.serviceMinutes ?? widget.totalMinutes)} min reserved on confirmation (30-minute blocks)',
              style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
        ])),
        const SizedBox(height: 20),
        if (teamReady && team.isNotEmpty) barberChips(),
        Text('Available times${loading || error != null ? '' : ' · ${slots.length}'}',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.text)),
        const SizedBox(height: 12),
        if (loading) ...[
          if (selected != null)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text('Checking your selected time…', style: TextStyle(color: AppColors.secondary, fontSize: 12)),
            ),
          loadingSlots(),
        ]
        else if (error != null) panel(Column(children: [Text(error!),
          TextButton(onPressed: () => loadSlots(reloadTeam: true), child: const Text('Retry'))]))
        else if (slots.isEmpty) panel(Text(chosenBarber != null
              ? '${chosenBarber!.name} has no free times this day. Try another date, or Any barber.'
              : 'No available times. The barber may be closed, fully booked, or have no saved hours. Try another date or barber.',
              style: const TextStyle(color: AppColors.secondary)))
          else ...groupedSlots(),
        if (scrollActions) actions,
      ]),
      bottomNavigationBar: scrollActions ? null : actions,

    );
  }
}