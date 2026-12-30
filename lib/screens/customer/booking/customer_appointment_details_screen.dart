// Used by Customer · Bookings · Appointment Details.
// Shows one appointment and its available actions.
// Shows a live appointment and its available actions.
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:haircut_appointment_booking_system/utils/booking_number.dart';
import '../../../widgets/customer/booking/customer_appointment_details_card.dart';
import '../../../constants/app_colors.dart';
import '../../../model/appointment.dart';
import '../../../repo/customer_appointments_repo.dart';
import '../../../widgets/customer/navigation_and_layout/customer_page_header.dart';
import '../../../widgets/customer/booking/customer_appointment_card.dart';
import '../../../widgets/customer/reviews/customer_review_action.dart';
import '../../../widgets/shared/primary_button.dart';
import 'customer_booking_service_screen.dart';
import 'customer_booking_time_screen.dart';
import '../../../repo/availability_repo.dart';

class CustomerAppointmentDetailsScreen extends StatefulWidget {
  const CustomerAppointmentDetailsScreen({super.key, required this.appointment});
  final CustomerAppointment appointment;

  @override
  State<CustomerAppointmentDetailsScreen> createState() => _CustomerAppointmentDetailsScreenState();
}

class _CustomerAppointmentDetailsScreenState extends State<CustomerAppointmentDetailsScreen> {
  // Reuse CustomerAppointmentsRepo from customer_appointments_repo.dart.
  final _repo = CustomerAppointmentsRepo();
  final _auth = FirebaseAuth.instance;
  StreamSubscription<CustomerAppointmentsResult>? _bookingSubscription;
  StreamSubscription<User?>? _authSubscription;
  Timer? _clock;
  CustomerAppointment? _appointment;
  bool _isCached = true;
  bool _unavailable = false;
  bool _loadError = false;
  bool _busy = false;
  String? _unsavedNotes;
  int _watchVersion = 0;

  bool get _ownsAppointment =>
      _auth.currentUser?.uid == widget.appointment.customerId;

  bool get _canEdit => _ownsAppointment && !_isCached && !_loadError &&
      !_unavailable && (_appointment?.canCancel(DateTime.now()) ?? false);

  bool get _canRepeat => _ownsAppointment && !_isCached && !_loadError &&
      !_unavailable && (_appointment?.canRepeat ?? false);

  @override
  void initState() {
    super.initState();
    // The list's record can be displayed while the server confirms it.
    if (_ownsAppointment) _appointment = widget.appointment;
    watchAppointment();
    _authSubscription = _auth.authStateChanges().listen((user) {
      // The screen may have closed while waiting for an async request.
      if (!mounted) return;
      if (user?.uid != widget.appointment.customerId) {
        _watchVersion++;
        _bookingSubscription?.cancel();
        setState(() {
          _appointment = null;
          _isCached = true;
          _unavailable = true;
          _loadError = false;
        });
      }
    });
    // Hide editing actions when the appointment reaches its start time.
    _clock = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) setState(() {});
    });
  }

  // Listens to the latest appointment data from Firestore.
  // Listen to this appointment so a status change reaches the details page while it is open.
  void watchAppointment() {
    final version = ++_watchVersion;
    _bookingSubscription?.cancel();
    if (!_ownsAppointment) {
      setState(() {
        _appointment = null;
        _isCached = true;
        _unavailable = true;
        _loadError = false;
      });
      return;
    }
    setState(() {
      _isCached = true;
      _loadError = false;
      _unavailable = false;
    });
    // Reuse the existing owner-scoped stream. Do not query all bookings.
    _bookingSubscription = _repo.watchMyAppointments(
      widget.appointment.customerId,
    ).listen((result) {
      if (!mounted || version != _watchVersion || !_ownsAppointment) return;
      CustomerAppointment? latest;
      for (final booking in result.appointments) {
        if (booking.id == widget.appointment.id) {
          latest = booking;
          break;
        }
      }
      setState(() {
        _isCached = result.isCached;
        _loadError = false;
        if (latest != null || !result.isCached) _appointment = latest;
        _unavailable = !result.isCached && latest == null;
      });
    }, onError: (Object error) {
      if (!mounted || version != _watchVersion) return;
      // Never continue displaying private details after a failed read.
      setState(() {
        _appointment = null;
        _isCached = true;
        _loadError = true;
      });
    });
  }

  @override
  void dispose() {
    _watchVersion++;
    // Release the controllers and listeners when this object is disposed.
    _clock?.cancel();
    _bookingSubscription?.cancel();
    _authSubscription?.cancel();
    super.dispose();
  }

  // Checks if the appointment changed before saving an action.
  bool sameAppointment(CustomerAppointment original) {
    final current = _appointment;
    return current != null && current.sameBooking(original);
  }

  // Tells the customer to check the updated appointment before continuing.
  void changedMessage() {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Appointment changed. Check the latest details and try again.'),
    ));
  }

  // Confirms cancellation and releases the booking through the repository.
  Future<void> cancelBooking() async {
    final b = _appointment;
    if (_busy || !_canEdit || b == null) return;
    final confirmed = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      scrollable: true,
      title: const Text('Cancel appointment?'),
      content: const Text('Your reserved time will become available to other customers. The cancelled appointment will stay in your history.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Keep booking')),
        TextButton(onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger), child: const Text('Cancel appointment')),
      ],
    ));
    if (!mounted || confirmed != true || _busy) return;
    if (!_canEdit || !sameAppointment(b)) {
      changedMessage();
      return;
    }
    setState(() => _busy = true);
    try {
      await _repo.cancelAppointment(b.id, original: b);
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Appointment cancelled. View it in Past appointments. Remove any saved calendar event manually.')));
      Navigator.pop(context);
    } on StateError {
      if (!mounted) return;
      setState(() => _busy = false);
      changedMessage();
      watchAppointment();
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Could not confirm cancellation. Check your connection and refresh the appointment before trying again.')));
    }
  }

  // Lets the customer edit and save the appointment notes.
  Future<void> editNotes() async {
    final b = _appointment;
    if (_busy || !_canEdit || b == null) return;
    final initialNotes = _unsavedNotes ?? b.notes;
    var value = initialNotes;
    final notes = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(builder: (context, update) {
        final trimmed = value.trim();
        final tooLong = trimmed.length > 500;
        final changed = trimmed != b.notes.trim();
        return AlertDialog(
          scrollable: true,
          title: const Text('Edit notes'),
          content: TextFormField(
            initialValue: initialNotes,
            onChanged: (text) => update(() => value = text),
            maxLines: 4,
            maxLength: 500,
            decoration: InputDecoration(
              helperText: _unsavedNotes == null ? null :
              'Recovered draft. Saved notes: ${b.notes.isEmpty ? "(empty)" : b.notes}',
              helperMaxLines: 8,
              counterText: '${trimmed.length} / 500',
              errorText: tooLong ? 'Shorten your notes. Some symbols count more than once.' : null,
              errorMaxLines: 3,
            ),
          ),
          actions: [
            if (_unsavedNotes != null)
              TextButton(onPressed: () {
                _unsavedNotes = null;
                Navigator.pop(ctx);
              }, child: const Text('Discard draft')),
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Back')),
            TextButton(
              onPressed: !changed || tooLong ? null : () => Navigator.pop(ctx, trimmed),
              child: const Text('Save'),
            ),
          ],
        );
      }),
    );
    if (!mounted || notes == null || _busy) return;
    _unsavedNotes = notes;
    if (!_canEdit || !sameAppointment(b)) {
      changedMessage();
      return;
    }
    setState(() => _busy = true);
    try {
      await _repo.updateNotes(b.id, notes, original: b);
      _unsavedNotes = null;
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Notes updated.')));
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Notes not saved. Check the appointment and reopen Edit notes to recover your draft.')));
    }
  }

  // Opens the booking flow using the current appointment details.
  // Pass the existing booking into the same screens used to pick a new slot.
  Future<void> reschedule() async {
    final b = _appointment;
    if (_busy || !_canEdit || b == null) return;
    setState(() => _busy = true);
    try {
      final Widget screen;
      if (b.status == 'pending') {
        screen = CustomerBookingServiceScreen(previousBarberId: b.barberId,
            previousServiceIds: b.serviceIds, editing: b);
      } else {
        // Reuse CustomerAvailabilityRepo from availability_repo.dart.
        final repo = CustomerAvailabilityRepo();
        final shop = await repo.getShopForReschedule(b.barberId);
        screen = CustomerBookingTimeScreen(barbers: [shop],
            serviceIds: b.serviceIds, totalMinutes: b.durationMinutes, totalPrice: b.price, editing: b);
      }
      if (!mounted) return;
      setState(() => _busy = false);
      if (!_canEdit || !sameAppointment(b)) {
        changedMessage();
        return;
      }
      final saved = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => screen));
      if (saved == true && mounted) Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open rescheduling. Please try again.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = _ownsAppointment ? _appointment : null;
    return PopScope(canPop: !_busy, child: Scaffold(
      backgroundColor: AppColors.background,
      // Reuse CustomerPageBody from customer_page_header.dart.
      body: CustomerPageBody(
        // Reuse CustomerPageHeader from customer_page_header.dart.
        header: CustomerPageHeader(
          title: 'Appointment details',
          showBack: true,
          onBack: _busy ? null : () => Navigator.maybePop(context),
        ),
        child: !_ownsAppointment || _unavailable || _loadError || b == null
            ? CustomerAppointmentStatusContent(signedIn: _ownsAppointment,
                loadError: _loadError, unavailable: _unavailable,
                onRetry: _busy ? null : watchAppointment)
            : ListView(keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 24), children: [
              // Reuse CustomerAppointmentStatus from customer_appointment_card.dart.
              Align(alignment: Alignment.centerLeft, child: CustomerAppointmentStatus(appointment: b)),
              // US37 / US #85: tell the customer who cancelled and why.
              if (b.cancelledBySalon || b.cancelledByAdmin) ...[
                const SizedBox(height: 12),
                // Reuse CustomerAppointmentCancellationCard from customer_appointment_details_card.dart.
                CustomerAppointmentCancellationCard(appointment: b),
              ],
              if (_isCached) ...[
                const SizedBox(height: 12),
                const Text('Showing saved details. Waiting for the latest server update.',
                    style: TextStyle(fontSize: 12, color: AppColors.secondary)),
                Align(alignment: Alignment.centerLeft, child: TextButton(
                    onPressed: _busy ? null : watchAppointment, child: const Text('Retry connection'))),
              ],
              const SizedBox(height: 18),
              // Reuse CustomerAppointmentDetailsCard from customer_appointment_details_card.dart.
              CustomerAppointmentDetailsCard(appointment: b),
              const SizedBox(height: 18),
              // US87: the short number to give KapalTime or the salon when asking about a booking.
              const Text('Booking number', style: TextStyle(fontSize: 12, color: AppColors.secondary)),
              const SizedBox(height: 5), SelectableText(bookingNumber(b.id),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.text)),
              const SizedBox(height: 12),
              const Text('Booking reference', style: TextStyle(fontSize: 12, color: AppColors.secondary)),
              const SizedBox(height: 5), SelectableText(b.id, style: const TextStyle(fontSize: 13, color: AppColors.text)),
              if (_canEdit) ...[
                const SizedBox(height: 24),
                // Reuse PrimaryButton from primary_button.dart.
                PrimaryButton(label: b.status == 'pending' ? 'Edit appointment' : 'Reschedule', icon: Icons.event_outlined, onPressed: _busy ? null : reschedule),
                const SizedBox(height: 10),
                OutlinedButton(onPressed: _busy ? null : editNotes, child: const Text('Edit notes')),
                const SizedBox(height: 10),
                SizedBox(height: 50, child: OutlinedButton.icon(
                  onPressed: _busy ? null : cancelBooking,
                  style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger,
                      side: const BorderSide(color: AppColors.danger),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  icon: _busy ? const SizedBox(width: 18, height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.danger)) : const Icon(Icons.event_busy_outlined),
                  label: Text(_busy ? 'Please wait...' : 'Cancel appointment'),
                )),
              ],
              if (!_isCached && !_busy && b.status == 'completed') ...[
                const SizedBox(height: 20),
                // Reuse CustomerReviewAction from customer_review_action.dart.
                CustomerReviewAction(key: ValueKey(b.id), appointment: b),
              ],
              if (_canRepeat) ...[
                const SizedBox(height: 20),
                const Text('Repeat this visit using the current service menu and a new available time. Previous notes and price are not copied.',
                    style: TextStyle(fontSize: 13, color: AppColors.secondary)),
                const SizedBox(height: 12),
                PrimaryButton(label: 'Book again', icon: Icons.replay_rounded, onPressed: _busy ? null : () async {
                  if (!_canRepeat || !sameAppointment(b)) return;
                  // Reuse CustomerBookingServiceScreen from customer_booking_service_screen.dart.
                  final confirmed = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => CustomerBookingServiceScreen(
                      previousBarberId: b.barberId, previousServiceIds: b.serviceIds)));
                  if (confirmed == true && context.mounted) Navigator.pop(context);
                }),
              ],
            ]),
      ),
    ));
  }
}
