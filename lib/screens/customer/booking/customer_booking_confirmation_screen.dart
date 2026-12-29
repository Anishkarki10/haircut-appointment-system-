// Used by Customer · Bookings · Confirmation.
// Checks the booking details before saving the appointment.
// Reviews the selected booking and confirms it before showing the receipt.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../widgets/customer/booking/customer_booking_confirmation_cards.dart';
import '../../../widgets/customer/booking/customer_booking_layout.dart';
import '../../../constants/app_colors.dart';
import '../../../model/booking_slot.dart';
import '../../../model/appointment.dart';
import '../../../repo/availability_repo.dart';
import '../../../utils/customer/booking/customer_booking_calendar.dart';
import '../../../widgets/customer/navigation_and_layout/customer_page_header.dart';
import '../../../widgets/shared/primary_button.dart';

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
  // Reuse CustomerAvailabilityRepo from availability_repo.dart.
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
    // Release the controllers and listeners when this object is disposed.
    notesController.dispose();
    super.dispose();
  }

  // Keep the same ID and notes on retry. Only a server-confirmed write
  // can turn this screen into a success screen.
  Future<void> confirmBooking() async {
    if (saving || savedId != null || !draft.valid) return;
    // Close the keyboard before starting the next action.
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
      // The screen may have closed while waiting for an async request.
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
  // The calendar action is separate from saving the appointment.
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

  // Moving a confirmed booking keeps the price it was booked at, even if the
  // salon has changed its prices since.
  bool get keepsPrice => widget.editing != null && widget.editing!.status != 'pending';

  int get totalPrice => keepsPrice ? widget.editing!.price : draft.price;

  // Opens the review screen for the appointment.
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

  // Displays the bottom actions for the current confirmation state.
  Widget bookingActions(bool confirmed) => CustomerBookingActions(
      gradient: false,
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
            // Reuse PrimaryButton from primary_button.dart.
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
  );

  @override
  Widget build(BuildContext context) {
    final confirmed = savedId != null;
    final scrollActions = customerBookingScrollActions(context, checkWidth: true);
    final actions = bookingActions(confirmed);
    return PopScope<bool>(
      canPop: !saving && !confirmed &&
          notesController.text.trim() == (widget.editing?.notes ?? '').trim(),
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) leaveReview();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        // Reuse CustomerPageBody from customer_page_header.dart.
        body: CustomerPageBody(
          // Reuse CustomerPageHeader from customer_page_header.dart.
          header: CustomerPageHeader(
            title: confirmed
                ? 'Booking summary'
                : widget.editing == null ? 'Review appointment' : 'Review changes',
            eyebrow: confirmed ? null : 'STEP 3 OF 3',
            showBack: !saving && !openingCalendar,
            backTooltip: confirmed ? 'Done' : 'Back',
            backIcon: confirmed ? Icons.check_rounded : Icons.arrow_back_rounded,
            onBack: leaveReview,
          ),
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
            children: [
              if (confirmed) CustomerBookingSuccessCard(editing: widget.editing != null, savedId: savedId!) else const CustomerBookingReviewHeader(),
              const SizedBox(height: 18),
              // Reuse CustomerBookingAppointmentDetails from customer_booking_confirmation_cards.dart.
              CustomerBookingAppointmentDetails(slot: slot),
              const SizedBox(height: 12),
              // Reuse CustomerBookingServicesDetails from customer_booking_confirmation_cards.dart.
              CustomerBookingServicesDetails(draft: draft, editing: widget.editing,
                keepsPrice: keepsPrice, totalPrice: totalPrice),
              const SizedBox(height: 12),
              if (!confirmed) CustomerBookingNotes(notesController: notesController,
                onChanged: () => setState(() => error = null),
                enabled: !saving && submittedNotes == null, submitted: submittedNotes != null)
              else if (submittedNotes?.isNotEmpty == true) CustomerBookingPanel(step: 3, child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Reuse CustomerBookingHeading from customer_booking_layout.dart.
                  const CustomerBookingHeading(text: 'Your notes', fontSize: 17),
                  const SizedBox(height: 8),
                  Text(submittedNotes!),
                ],
              )),
              if (error != null) ...[
                const SizedBox(height: 12),
                // Reuse CustomerBookingError from customer_booking_confirmation_cards.dart.
                CustomerBookingError(message: error!),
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
        ),
        bottomNavigationBar: scrollActions ? null : actions,
      ),
    );
  }
}
