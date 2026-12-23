import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../constants/shared/app_colors.dart';
import '../../constants/shared/service_catalog.dart';
import '../../model/barber_schedule_model.dart';
import '../../model/shared/appointment.dart';
import '../../repo/customer/customer_appointments_repo.dart';
import '../../widgets/shared/app_logo.dart';
import '../../widgets/customer/customer_appointment_card.dart';
import '../../widgets/shared/review_widgets.dart';
import '../../widgets/shared/primary_button.dart';
import 'customer_booking_screen.dart';
import 'customer_booking_time_screen.dart';
import '../../repo/shared/availability_repo.dart';
import '../../model/shared/shop_model.dart';

class CustomerAppointmentDetailsScreen extends StatefulWidget {
  const CustomerAppointmentDetailsScreen({super.key, required this.appointment});
  final CustomerAppointment appointment;

  @override
  State<CustomerAppointmentDetailsScreen> createState() => _CustomerAppointmentDetailsScreenState();
}

class _CustomerAppointmentDetailsScreenState extends State<CustomerAppointmentDetailsScreen> {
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
  // The salon's named barbers, to show who cuts. Empty if it has none.
  List<SalonBarber> _team = [];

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
    loadTeam();
    _authSubscription = _auth.authStateChanges().listen((user) {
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

  // If this fails, the owner's name is shown as before.
  Future<void> loadTeam() async {
    try {
      final team = await CustomerAvailabilityRepo().getBarbers(widget.appointment.barberId);
      if (mounted) setState(() => _team = team);
    } catch (e) {
      debugPrint('Barber list: $e');
    }
  }

  // The named barber on the booking's chair, else the saved barber name.
  String _barberLabel(CustomerAppointment b) {
    for (final member in _team) {
      if (member.chair == b.chair) return member.name;
    }
    return b.barberName.isEmpty ? 'Not recorded' : b.barberName;
  }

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
    _clock?.cancel();
    _bookingSubscription?.cancel();
    _authSubscription?.cancel();
    super.dispose();
  }

  bool sameAppointment(CustomerAppointment original) {
    final current = _appointment;
    return current != null && current.id == original.id &&
        current.status == original.status &&
        current.barberId == original.barberId &&
        current.startTime == original.startTime &&
        current.endTime == original.endTime &&
        current.notes == original.notes &&
        current.price == original.price &&
        current.serviceIds.join(',') == original.serviceIds.join(',');
  }

  void changedMessage() {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Appointment changed. Check the latest details and try again.'),
    ));
  }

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
      await _repo.cancelAppointment(b.id);
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Appointment cancelled. View it in Past appointments. Remove any saved calendar event manually.')));
      Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Could not confirm cancellation. Check your connection and refresh the appointment before trying again.')));
    }
  }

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

  Future<void> reschedule() async {
    final b = _appointment;
    if (_busy || !_canEdit || b == null) return;
    setState(() => _busy = true);
    try {
      final Widget screen;
      if (b.status == 'pending') {
        screen = CustomerBookingScreen(previousBarberId: b.barberId,
            previousServiceIds: b.serviceIds, editing: b);
      } else {
        final repo = CustomerAvailabilityRepo();
        final doc = await repo.db.collection('shops').doc(b.barberId).get();
        final data = doc.data();
        if (data == null) throw StateError('Barber unavailable');
        screen = CustomerBookingTimeScreen(barbers: [ShopModel.fromFirestore(doc.id, data)],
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

  Widget detail(IconData icon, String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, size: 20, color: AppColors.primary), const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.text)),
      ])),
    ]),
  );

  Widget statusContent() {
    final signedIn = _ownsAppointment;
    if (signedIn && !_loadError && !_unavailable) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }
    return ListView(padding: const EdgeInsets.all(24), children: [
      const SizedBox(height: 32),
      Icon(_loadError ? Icons.cloud_off_outlined : Icons.event_busy_outlined,
          size: 42, color: AppColors.secondary),
      const SizedBox(height: 16),
      Text(!signedIn ? 'Sign in to view this appointment.' :
      _loadError ? 'Could not load appointment details.' : 'Appointment unavailable.',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 16, color: AppColors.text)),
      if (signedIn) ...[
        const SizedBox(height: 16),
        PrimaryButton(label: 'Retry', onPressed: _busy ? null : watchAppointment),
      ],
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final b = _ownsAppointment ? _appointment : null;
    return PopScope(canPop: !_busy, child: Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(backgroundColor: AppColors.background, surfaceTintColor: Colors.transparent,
          foregroundColor: AppColors.text, centerTitle: true, title: const AppLogo(size: 34, showText: false)),
      body: !_ownsAppointment || _unavailable || _loadError || b == null
          ? statusContent()
          : ListView(keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(18, 16, 18, 24 + MediaQuery.paddingOf(context).bottom), children: [
            const Text('Appointment details', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w700, color: AppColors.text)),
            const SizedBox(height: 8),
            Align(alignment: Alignment.centerLeft, child: CustomerAppointmentStatus(appointment: b)),
            // US37: tell the customer why the salon cancelled.
            if (b.cancelledBySalon) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: const Color(0xFFFDECEA), borderRadius: BorderRadius.circular(14)),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Icon(Icons.storefront_outlined, size: 20, color: Color(0xFFB3261E)),
                  const SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('The salon cancelled this appointment',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.text)),
                    if (b.cancelReason.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text('Reason: ${b.cancelReason}', style: const TextStyle(fontSize: 13, color: AppColors.secondary)),
                    ],
                  ])),
                ]),
              ),
            ],
            if (_isCached) ...[
              const SizedBox(height: 12),
              const Text('Showing saved details. Waiting for the latest server update.',
                  style: TextStyle(fontSize: 12, color: AppColors.secondary)),
              Align(alignment: Alignment.centerLeft, child: TextButton(
                  onPressed: _busy ? null : watchAppointment, child: const Text('Retry connection'))),
            ],
            const SizedBox(height: 18),
            Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: AppColors.surface,
                borderRadius: BorderRadius.circular(22), border: Border.all(color: AppColors.border)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  detail(Icons.storefront_outlined, 'Barbershop', b.shopName.isEmpty ? 'Not recorded' : b.shopName),
                  detail(Icons.person_outline, 'Barber', _barberLabel(b)),
                  detail(Icons.calendar_today_outlined, 'Date', b.dateLabel),
                  detail(Icons.schedule, 'Time (Nepal)', b.timeLabel),
                  detail(Icons.content_cut, 'Services', b.serviceLabel),
                  detail(Icons.timelapse, 'Duration', '${b.durationMinutes} min'),
                  detail(Icons.notes_rounded, 'Your notes', b.notes.trim().isEmpty ? 'No notes added' : b.notes),
                  const Divider(color: AppColors.border),
                  Row(children: [const Expanded(child: Text('Booked total', style: TextStyle(fontWeight: FontWeight.w600))),
                    Text(formatRupees(b.price), style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700, color: AppColors.primary))]),
                ])),
            const SizedBox(height: 18),
            const Text('Booking reference', style: TextStyle(fontSize: 12, color: AppColors.secondary)),
            const SizedBox(height: 5), SelectableText(b.id, style: const TextStyle(fontSize: 13, color: AppColors.text)),
            if (_canEdit) ...[
              const SizedBox(height: 24),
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
              CustomerReviewAction(key: ValueKey(b.id), appointment: b),
            ],
            if (_canRepeat) ...[
              const SizedBox(height: 20),
              const Text('Repeat this visit using the current service menu and a new available time. Previous notes and price are not copied.',
                  style: TextStyle(fontSize: 13, color: AppColors.secondary)),
              const SizedBox(height: 12),
              PrimaryButton(label: 'Book again', icon: Icons.replay_rounded, onPressed: _busy ? null : () async {
                if (!_canRepeat || !sameAppointment(b)) return;
                final confirmed = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => CustomerBookingScreen(
                    previousBarberId: b.barberId, previousServiceIds: b.serviceIds)));
                if (confirmed == true && context.mounted) Navigator.pop(context);
              }),
            ],
          ]),
    ));
  }
}