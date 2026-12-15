import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/service_catalog.dart';
import '../model/barber_schedule_model.dart';
import '../model/customer_booking_slot.dart';
import '../model/customer_appointment.dart';
import '../repo/customer_availability_repo.dart';
import '../utils/customer_booking_calendar.dart';
import '../widgets/app_logo.dart';
import '../widgets/primary_button.dart';

class CustomerBookingConfirmationScreen extends StatefulWidget {
  const CustomerBookingConfirmationScreen({super.key, required this.draft, this.editing});

  final CustomerAppointment? editing;
  final CustomerSlotDraft draft;

  @override
  State<CustomerBookingConfirmationScreen> createState() =>
      _CustomerBookingConfirmationScreenState();
}

class _CustomerBookingConfirmationScreenState
    extends State<CustomerBookingConfirmationScreen> {
  final repo = CustomerAvailabilityRepo();
  final notesController = TextEditingController();
  late final String requestId;
  String? savedId;
  String? submittedNotes;
  String? error;
  bool saving = false;
  bool openingCalendar = false;

  CustomerSlotDraft get draft => widget.draft;
  CustomerBookingSlot get slot => draft.slot;

  @override
  void initState() {
    super.initState();
    requestId = widget.editing?.id ?? repo.newBookingId();
    notesController.text = widget.editing?.notes ?? '';
  }

  @override
  void dispose() {
    notesController.dispose();
    super.dispose();
  }

  // Keep the same ID and notes on retry. Only a server-confirmed write
  // can turn this screen into a success screen.
  Future<void> confirmBooking() async {
    if (saving || savedId != null || !draft.valid) return;
    FocusScope.of(context).unfocus();
    submittedNotes ??= notesController.text.trim();
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final id = widget.editing == null
          ? await repo.reserve(draft, bookingId: requestId, notes: submittedNotes!)
          : await repo.reschedule(widget.editing!, draft, submittedNotes!);
      if (!mounted) return;
      setState(() => savedId = id);
    } on StateError catch (e) {
      if (mounted) setState(() => error = e.message.toString());
    } on FirebaseException catch (e) {
      if (mounted) {
        setState(() => error = e.code == 'permission-denied'
            ? 'Booking was not confirmed. Check the account and booking rules, or choose another time.'
            : 'Could not verify the booking. Retry here to check the same booking reference.');
      }
    } catch (e) {
      debugPrint('Booking confirmation: $e');
      if (mounted) setState(() => error =
      'Could not verify the booking. Please retry here.');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  // Calendar failure does not change the confirmed Firestore booking.
  Future<void> openCalendar() async {
    final id = savedId;
    if (id == null || openingCalendar) return;
    setState(() => openingCalendar = true);
    String message;
    try {
      final opened = await addBookingToCalendar(draft, id);
      message = opened
          ? 'Use Save in your calendar if prompted. Your request is still sent to the salon.'
          : 'Calendar was not opened or saved. Your request is still sent to the salon.';
    } catch (_) {
      message = 'Calendar is unavailable. Your request is still sent to the salon.';
    }
    if (!mounted) return;
    setState(() => openingCalendar = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  String timeLabel(int minutes) {
    final hour = minutes ~/ 60;
    final displayHour = hour % 12 == 0 ? 12 : hour % 12;
    final minute = (minutes % 60).toString().padLeft(2, '0');
    return '$displayHour:$minute ${hour % 24 < 12 ? 'AM' : 'PM'}';
  }

  Widget panel(Widget child) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.border),
    ),
    child: child,
  );

  Widget detail(IconData icon, String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, size: 20, color: AppColors.primary),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.text)),
      ])),
    ]),
  );

  Widget appointmentDetails() => panel(Column(children: [
    detail(Icons.storefront_outlined, 'Barbershop', slot.barber.name),
    detail(Icons.person_outline, 'Barber', slot.barber.barberName.isEmpty
        ? slot.barber.name : slot.barber.barberName),
    detail(Icons.location_on_outlined, 'Address', slot.barber.address),
    const Divider(color: AppColors.border),
    detail(Icons.calendar_today_outlined, 'Date', BarberScheduleModel.dateKey(slot.date)),
    detail(Icons.schedule, 'Time (Nepal)',
        '${timeLabel(slot.startMinute)} – ${timeLabel(slot.endMinute)}'),
  ]));

  Widget serviceDetails() => panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Text('Selected services', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
    const SizedBox(height: 6),
    for (final service in draft.services)
      ListTile(contentPadding: EdgeInsets.zero, dense: true,
          title: Text(service.name), subtitle: Text('${service.minutes} min'),
          trailing: Text(formatRupees(service.price), style: const TextStyle(fontWeight: FontWeight.w600))),
    const Divider(color: AppColors.border),
    Text('Service duration: ${draft.minutes} min'),
    const SizedBox(height: 5),
    Text('Reserved time: ${reservedMinutesFor(draft.minutes)} min',
        style: const TextStyle(color: AppColors.secondary, fontSize: 12)),
    const SizedBox(height: 12),
    Row(children: [
      const Expanded(child: Text('Total price', style: TextStyle(fontWeight: FontWeight.w600))),
      Text(formatRupees(draft.price), style: const TextStyle(fontSize: 22,
          color: AppColors.primary, fontWeight: FontWeight.w700)),
    ]),
  ]));

  Widget successHeader() => Column(children: [
    const SizedBox(height: 10),
    Container(width: 66, height: 66,
        decoration: const BoxDecoration(color: AppColors.selected, shape: BoxShape.circle),
        child: const Icon(Icons.check_circle_outline, color: AppColors.primary, size: 42)),
    const SizedBox(height: 12),
    Text(widget.editing == null ? 'Request sent' : 'Appointment updated', style: const TextStyle(fontSize: 25,
        fontWeight: FontWeight.w700, color: AppColors.text)),
    const SizedBox(height: 7),
    Text(widget.editing == null ? 'Your time is held. Waiting for the salon to confirm.' : 'Your appointment has been updated. Edit any old calendar event manually.', textAlign: TextAlign.center,
        style: TextStyle(color: AppColors.secondary)),
    const SizedBox(height: 8),
    SelectableText('Reference: $savedId', style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
  ]);

  @override
  Widget build(BuildContext context) {
    final confirmed = savedId != null;
    final media = MediaQuery.of(context);
    final scrollActions = media.viewInsets.bottom > 0 ||
        media.size.height - media.padding.vertical < 520 ||
        media.textScaler.scale(14) > 20;
    final actions = SafeArea(top: false, child: Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
      decoration: const BoxDecoration(color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border))),
      child: confirmed ? Column(mainAxisSize: MainAxisSize.min, children: [
        OutlinedButton.icon(onPressed: openingCalendar ? null : openCalendar,
            icon: const Icon(Icons.calendar_month_outlined),
            label: Text(openingCalendar ? 'Opening calendar...' : 'Add to phone calendar')),
        const SizedBox(height: 8),
        PrimaryButton(label: 'Done', onPressed: openingCalendar ? null : () => Navigator.pop(context, true)),
      ]) : PrimaryButton(label: saving ? 'Confirming...' : submittedNotes != null ? 'Retry confirmation' : (widget.editing == null ? 'Confirm booking' : 'Save changes'),
          onPressed: saving || !draft.valid ? null : confirmBooking),
    ));
    return PopScope<bool>(
      canPop: !saving && !confirmed,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && confirmed && !openingCalendar) Navigator.pop(context, true);
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(backgroundColor: AppColors.background,
            surfaceTintColor: Colors.transparent, centerTitle: true,
            foregroundColor: AppColors.text, automaticallyImplyLeading: false,
            leading: saving || openingCalendar ? null : IconButton(
                tooltip: confirmed ? 'Done' : 'Back', icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.pop(context, confirmed ? true : null)),
            title: const AppLogo(size: 34, showText: false)),
        body: ListView(keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: const EdgeInsets.fromLTRB(18, 12, 18, 24), children: [
          if (confirmed) successHeader() else ...[
            Row(children: List.generate(3, (index) => Expanded(child: Container(
              height: 4, margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(4)),
            )))),
            const SizedBox(height: 16),
            const Text('STEP 3 OF 3', style: TextStyle(color: AppColors.primary,
                fontSize: 11, letterSpacing: 1.4, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            const Text('Review appointment', style: TextStyle(fontSize: 26,
                fontWeight: FontWeight.w700, color: AppColors.text)),
            const SizedBox(height: 6),
            const Text('Check your details before confirming.', style: TextStyle(color: AppColors.secondary)),
          ],
          const SizedBox(height: 18),
          appointmentDetails(),
          const SizedBox(height: 12),
          serviceDetails(),
          const SizedBox(height: 12),
          if (!confirmed) panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Notes for your barber (optional)', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            TextField(controller: notesController, enabled: !saving && submittedNotes == null,
                maxLines: 3, maxLength: 500, textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(hintText: 'Any preferences for your visit?',
                    filled: true, fillColor: AppColors.selected,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none))),
            if (submittedNotes != null) const Text('Notes are kept unchanged when retrying this booking.',
                style: TextStyle(fontSize: 12, color: AppColors.secondary)),
          ])) else if (submittedNotes?.isNotEmpty == true) panel(Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Your notes', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8), Text(submittedNotes!),
          ])),
          if (error != null) ...[
            const SizedBox(height: 12),
            panel(Text(error!, style: const TextStyle(color: AppColors.danger))),
          ],
          const SizedBox(height: 12),
          if (!confirmed) const Text('Confirm to reserve your appointment. Availability is checked again before saving.',
              style: TextStyle(fontSize: 12, color: AppColors.secondary)),
          if (scrollActions) actions,
        ]),
        bottomNavigationBar: scrollActions ? null : actions,
      ),
    );
  }
}