import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../constants/shared/app_colors.dart';
import '../../constants/shared/service_catalog.dart';
import '../../model/barber_schedule_model.dart';
import '../../model/shared/booking_slot.dart';
import '../../model/shared/appointment.dart';
import '../../repo/shared/availability_repo.dart';
import '../../utils/customer/customer_booking_calendar.dart';
import '../../widgets/shared/app_logo.dart';
import '../../widgets/shared/primary_button.dart';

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
    final notes = notesController.text.trim();
    if (submittedNotes == null && notes.length > 500) {
      setState(() => error = 'Shorten your notes. Some symbols count more than once.');
      return;
    }
    submittedNotes ??= notes;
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
      if (mounted) {
        setState(() {
          error = 'Could not verify the booking. Please retry here.';
        });
      }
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
      final opened = await addBookingToCalendar(draft, id, price: totalPrice,
          bookedServices: keepsPrice ? widget.editing!.serviceLabel : null);
      message = opened
          ? 'Use Save in your calendar if prompted. Your booking is confirmed.'
          : 'Calendar was not opened or saved. Your booking is still confirmed.';
    } catch (_) {
      message = 'Calendar is unavailable. Your booking is still confirmed.';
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
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.surface, AppColors.selected],
      ),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.border),
      boxShadow: const [
        BoxShadow(color: Color(0x0C235F46), blurRadius: 12, offset: Offset(0, 4)),
      ],
    ),
    child: child,
  );

  Widget iconTile(IconData icon) => Container(
    width: 38,
    height: 38,
    decoration: BoxDecoration(
      color: AppColors.avatar,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Icon(icon, size: 19, color: AppColors.primary),
  );

  Widget sectionHeading(String title) => Text(
    title,
    style: const TextStyle(
      fontSize: 17,
      fontWeight: FontWeight.w700,
      color: AppColors.text,
    ),
  );

  Widget detail(IconData icon, String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        iconTile(icon),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
              const SizedBox(height: 4),
              Text(value, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.text)),
            ],
          ),
        ),
      ],
    ),
  );

  Widget appointmentDetails() => panel(Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      sectionHeading('Appointment details'),
      const SizedBox(height: 8),
      detail(Icons.storefront_outlined, 'Barbershop', slot.barber.name),
      // The barber the customer picked, if any (named barbers).
      detail(Icons.person_outline, 'Barber', slot.chosenBarber?.name ??
          (slot.namedTeam ? 'First free barber'
              : slot.barber.barberName.isEmpty ? slot.barber.name : slot.barber.barberName)),
      detail(Icons.location_on_outlined, 'Address', slot.barber.address),
      const Divider(color: AppColors.border),
      detail(Icons.calendar_today_outlined, 'Date', BarberScheduleModel.dateKey(slot.date)),
      detail(Icons.schedule, 'Time (Nepal)',
          '${timeLabel(slot.startMinute)} – ${timeLabel(slot.endMinute)}'),
    ],
  ));

  // Moving a confirmed booking keeps the price it was booked at, even if the
  // salon has changed its prices since.
  bool get keepsPrice => widget.editing != null && widget.editing!.status != 'pending';

  int get totalPrice => keepsPrice ? widget.editing!.price : draft.price;

  Widget serviceDetails() => panel(Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      sectionHeading('Selected services'),
      const SizedBox(height: 8),
      if (keepsPrice) ...[
        Text(widget.editing!.serviceLabel,
            style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.text)),
        const SizedBox(height: 6),
        const Text('Your original price and duration are unchanged.',
            style: TextStyle(fontSize: 12, color: AppColors.secondary)),
      ] else for (final service in draft.services)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              iconTile(Icons.content_cut),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(service.name, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.text)),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        Text('${draft.slot.barber.minutesOf(service)} min', style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
                        Text(formatRupees(draft.slot.barber.priceOf(service)),
                            style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.primary)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      const Divider(color: AppColors.border),
      const SizedBox(height: 5),
      Text('Service duration: ${draft.minutes} min'),
      const SizedBox(height: 5),
      Text('Reserved time: ${reservedMinutesFor(draft.minutes)} min',
          style: const TextStyle(color: AppColors.secondary, fontSize: 12)),
      const SizedBox(height: 14),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.avatar,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 6,
          children: [
            const Text('Total price', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.primary)),
            Text(formatRupees(totalPrice), style: const TextStyle(fontSize: 22,
                color: AppColors.primary, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
      if (keepsPrice) ...[
        const SizedBox(height: 6),
        const Text('Same price as when you booked.',
            style: TextStyle(fontSize: 12, color: AppColors.secondary)),
      ],
    ],
  ));

  Widget successHeader() => panel(Column(
    children: [
      const SizedBox(height: 4),
      Container(
        width: 76,
        height: 76,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF50906C), AppColors.primary],
          ),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: const [
            BoxShadow(color: Color(0x20235F46), blurRadius: 16, offset: Offset(0, 5)),
          ],
        ),
        child: const Icon(Icons.check_rounded, color: Colors.white, size: 40),
      ),
      const SizedBox(height: 14),
      Text(
        widget.editing == null ? 'Booking confirmed!' : 'Appointment updated',
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.text),
      ),
      const SizedBox(height: 8),
      Text(
        widget.editing == null
            ? 'Your appointment has been reserved.'
            : 'Your appointment has been updated. Edit any old calendar event manually.',
        textAlign: TextAlign.center,
        style: const TextStyle(color: AppColors.secondary),
      ),
      const SizedBox(height: 16),
      const Divider(color: AppColors.border),
      const SizedBox(height: 8),
      const Text('Booking reference', style: TextStyle(fontSize: 12, color: AppColors.secondary)),
      const SizedBox(height: 5),
      SelectableText(savedId!, textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primary)),
    ],
  ));

  Future<void> leaveReview() async {
    if (saving || openingCalendar) return;
    if (savedId != null) {
      Navigator.pop(context, true);
      return;
    }
    if (notesController.text.trim() != (widget.editing?.notes ?? '').trim()) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          scrollable: true,
          title: const Text('Discard your notes?'),
          content: const Text('Returning to available times will discard your unsaved notes.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('Stay')),
            TextButton(onPressed: () => Navigator.pop(dialog, true), child: const Text('Discard')),
          ],
        ),
      );
      if (!mounted || discard != true) return;
    }
    Navigator.pop(context);
  }

  Widget notesPanel() => panel(Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      sectionHeading('Notes for your barber'),
      const SizedBox(height: 4),
      const Text('Optional · Share any preferences for your visit.',
          style: TextStyle(fontSize: 12, color: AppColors.secondary)),
      const SizedBox(height: 12),
      TextField(
        controller: notesController,
        onChanged: (_) => setState(() => error = null),
        buildCounter: (context, {required currentLength, required isFocused, required maxLength}) {
          final used = notesController.text.trim().length;
          return Text('$used / 500', style: TextStyle(
            color: used > 500 ? AppColors.danger : AppColors.secondary,
          ));
        },
        enabled: !saving && submittedNotes == null,
        maxLines: 3,
        maxLength: 500,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          hintText: 'Any preferences for your visit?',
          filled: true,
          fillColor: AppColors.surface,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.primary)),
        ),
      ),
      if (submittedNotes != null) const Text('Notes are kept unchanged when retrying this booking.',
          style: TextStyle(fontSize: 12, color: AppColors.secondary)),
    ],
  ));

  Widget errorPanel() => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.dangerLight,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.error_outline, color: AppColors.danger, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(error!, style: const TextStyle(color: AppColors.danger))),
      ],
    ),
  );

  Widget reviewHeader() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(children: List.generate(3, (index) => Expanded(child: Container(
        height: 4,
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(4)),
      )))),
      const SizedBox(height: 16),
      const Text('STEP 3 OF 3', style: TextStyle(color: AppColors.primary,
          fontSize: 11, letterSpacing: 1.4, fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      Text(widget.editing == null ? 'Review appointment' : 'Review changes',
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: AppColors.text)),
      const SizedBox(height: 6),
      const Text('Check your details before confirming.', style: TextStyle(color: AppColors.secondary)),
    ],
  );

  Widget bookingActions(bool confirmed) => SafeArea(
    top: false,
    child: Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (saving || openingCalendar) ...[
            const LinearProgressIndicator(color: AppColors.primary, backgroundColor: AppColors.avatar),
            const SizedBox(height: 10),
          ],
          if (confirmed) ...[
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: openingCalendar ? null : openCalendar,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.disabled),
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.calendar_month_outlined, size: 19),
                    const SizedBox(width: 8),
                    Flexible(child: Text(openingCalendar ? 'Opening calendar...' : 'Add to phone calendar', textAlign: TextAlign.center)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            PrimaryButton(label: 'Done', icon: Icons.check_rounded,
                onPressed: openingCalendar ? null : () => Navigator.pop(context, true)),
          ] else
            PrimaryButton(
              label: saving ? 'Confirming...' : submittedNotes != null ? 'Retry confirmation' : (widget.editing == null ? 'Confirm booking' : 'Save changes'),
              icon: saving ? null : Icons.arrow_forward_rounded,
              onPressed: saving || !draft.valid ? null : confirmBooking,
            ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final confirmed = savedId != null;
    final media = MediaQuery.of(context);
    final scrollActions = media.viewInsets.bottom > 0 ||
        media.size.height - media.padding.vertical < 520 ||
        media.size.width < 340 || media.textScaler.scale(14) > 20;
    final actions = bookingActions(confirmed);
    return PopScope<bool>(
      canPop: !saving && !confirmed &&
          notesController.text.trim() == (widget.editing?.notes ?? '').trim(),
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) leaveReview();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          surfaceTintColor: Colors.transparent,
          centerTitle: true,
          foregroundColor: AppColors.text,
          automaticallyImplyLeading: false,
          leading: saving || openingCalendar ? null : IconButton(
            tooltip: confirmed ? 'Done' : 'Back',
            icon: const Icon(Icons.arrow_back),
            onPressed: leaveReview,
          ),
          title: const AppLogo(size: 34, showText: false),
        ),
        body: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
          children: [
            if (confirmed) successHeader() else reviewHeader(),
            const SizedBox(height: 18),
            appointmentDetails(),
            const SizedBox(height: 12),
            serviceDetails(),
            const SizedBox(height: 12),
            if (!confirmed) notesPanel()
            else if (submittedNotes?.isNotEmpty == true) panel(Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                sectionHeading('Your notes'),
                const SizedBox(height: 8),
                Text(submittedNotes!),
              ],
            )),
            if (error != null) ...[
              const SizedBox(height: 12),
              errorPanel(),
            ],
            const SizedBox(height: 12),
            if (!confirmed) const Text(
              'Confirm to reserve your appointment. Availability is checked again before saving.',
              style: TextStyle(fontSize: 12, color: AppColors.secondary),
            ),
            if (scrollActions) ...[
              const SizedBox(height: 12),
              actions,
            ],
          ],
        ),
        bottomNavigationBar: scrollActions ? null : actions,
      ),
    );
  }
}