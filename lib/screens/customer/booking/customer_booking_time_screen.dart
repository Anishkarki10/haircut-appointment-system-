// Used by Customer · Bookings · Booking Time.
// Finds slots that fit the selected services.
// Lets the customer select a date, barber and available time slot.
import 'dart:async';

import 'package:flutter/material.dart';

import '../../../widgets/customer/booking/customer_booking_slots.dart';
import '../../../widgets/customer/booking/customer_booking_date_and_barber_picker.dart';
import '../../../widgets/customer/booking/customer_booking_shimmer.dart';
import '../../../widgets/customer/booking/customer_booking_layout.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/service_catalog.dart';
import '../../../model/barber_schedule_model.dart';
import '../../../model/booking_slot.dart';
import '../../../model/appointment.dart';
import '../../../repo/availability_repo.dart';
import '../../../widgets/customer/navigation_and_layout/customer_page_header.dart';
import '../../../widgets/shared/primary_button.dart';
import '../../../model/shop_model.dart';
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
  // Reuse CustomerAvailabilityRepo from availability_repo.dart.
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

  // Checks whether the selected shop or services are still available.
  String? menuError(List<CustomerBookingSlot> times) {
    // A confirmed move keeps its booked duration even after a menu change.
    if (bookedMinutes != null) return null;
    final checked = <String>{};
    for (final time in times) {
      if (!checked.add(time.barber.placeId)) continue;
      // Reuse CustomerSlotDraft from booking_slot.dart.
      final draft = CustomerSlotDraft(slot: time, serviceIds: widget.serviceIds);
      if (!draft.valid) {
        return 'The service menu changed. Go back and review your services.';
      }
    }
    return null;
  }

  // Refreshes the times when the page is opened again.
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
    // Set up the initial data or controller when this screen opens.
    WidgetsBinding.instance.addObserver(this);
    refreshTimer = Timer.periodic(const Duration(minutes: 1), (_) => refreshSlots());
    loadSlots(reloadTeam: true);
  }

  bool teamReady = false;
  bool restoreChoice = true;

  // Reads the available shop barbers for the time picker.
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

  // Lets the customer choose one of the available barbers or shops.
  void chooseBarber(SalonBarber? barber) {
    if (barber?.chair == chosenBarber?.chair) return;
    setState(() => chosenBarber = barber);
    loadSlots();
  }

  // Ignore older requests if the customer changes the date quickly.
  // Refresh the available times for the current date and barber.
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

  // Opens the calendar to select the appointment date.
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
        // Reuse CustomerBookingConfirmationScreen from customer_booking_confirmation_screen.dart.
        builder: (_) => CustomerBookingConfirmationScreen(
          draft: CustomerSlotDraft(slot: checked, serviceIds: draft.serviceIds, bookedMinutes: bookedMinutes),
          editing: widget.editing,
        ),
      ));
      // The screen may have closed while waiting for an async request.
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
    final scrollActions = customerBookingScrollActions(context);
    // Reuse CustomerBookingActions from customer_booking_layout.dart.
    final actions = CustomerBookingActions(
      // Reuse PrimaryButton from primary_button.dart.
      child: PrimaryButton(label: loading && selected != null
          ? 'Checking selected time…' : 'Continue to review', icon: Icons.arrow_forward_rounded,
          onPressed: !loading && error == null && selected != null ? reviewSlot : null),
    );
    return Scaffold(backgroundColor: AppColors.background,
      // Reuse CustomerPageBody from customer_page_header.dart.
      body: CustomerPageBody(
        // Reuse CustomerPageHeader from customer_page_header.dart.
        header: CustomerPageHeader(
          title: 'Choose date & time',
          eyebrow: 'STEP 2 OF 3',
          showBack: true,
          onBack: () => Navigator.maybePop(context),
          // Reuse CustomerHeaderButton from customer_page_header.dart.
          action: CustomerHeaderButton(
            icon: Icons.refresh_rounded,
            tooltip: 'Refresh availability',
            onPressed: loading ? null : () => loadSlots(reloadTeam: true),
          ),
        ),
        child: ListView(keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: const EdgeInsets.fromLTRB(18, 8, 18, 24), children: [
          const Text('Available times follow the barber’s saved schedule. All times are Nepal time.',
              style: TextStyle(color: AppColors.secondary, fontSize: 13)),
          const SizedBox(height: 18),
          // Reuse CustomerBookingDatePicker from customer_booking_date_and_barber_picker.dart.
          CustomerBookingDatePicker(date: date, today: today,
            onChanged: (day) => loadSlots(newDate: day), onPickDate: pickDate),
          const SizedBox(height: 18),
          // Reuse CustomerBookingPanel from customer_booking_layout.dart.
          CustomerBookingPanel(step: 2, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('$minutesLabel of services · $priceLabel',
                style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.text)),
            const SizedBox(height: 4),
            Text('${reservedMinutesFor(selected?.serviceMinutes ?? widget.totalMinutes)} min reserved on confirmation (30-minute blocks)',
                style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
          ])),
          const SizedBox(height: 20),
          if (teamReady && team.isNotEmpty) CustomerBookingBarberChips(team: team, chosenBarber: chosenBarber, onChanged: chooseBarber),
          Text('Available times${loading || error != null ? '' : ' · ${slots.length}'}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.text)),
          const SizedBox(height: 12),
          if (loading) ...[
            if (selected != null)
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text('Checking your selected time…', style: TextStyle(color: AppColors.secondary, fontSize: 12)),
              ),
            // Reuse CustomerBookingShimmer from customer_booking_shimmer.dart.
            const CustomerBookingShimmer(),
          ]
          else if (error != null) CustomerBookingPanel(step: 2, child: Column(children: [Text(error!),
            TextButton(onPressed: () => loadSlots(reloadTeam: true), child: const Text('Retry'))]))
          else if (slots.isEmpty) CustomerBookingPanel(step: 2, child: Text(chosenBarber != null
                ? '${chosenBarber!.name} has no free times this day. Try another date, or Any barber.'
                : 'No available times. The barber may be closed, fully booked, or have no saved hours. Try another date or barber.',
                style: const TextStyle(color: AppColors.secondary)))
            else ...customerBookingSlots(slots: slots, selected: selected,
              slotPrice: slotPrice, onSelected: (slot) => setState(() => selected = slot)),
          if (scrollActions) actions,
        ]),
      ),
      bottomNavigationBar: scrollActions ? null : actions,

    );
  }
}
