import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../../../constants/shared/app_colors.dart';
import '../../../model/shared/appointment.dart';
import '../../../repo/customer/customer_appointments_repo.dart';
import '../../../utils/customer/customer_connection.dart';
import '../../../widgets/customer/booking/customer_appointment_card.dart';
import '../../../widgets/customer/customer_connection_card.dart';
import '../../../widgets/customer/customer_page_header.dart';
import '../../../widgets/shared/primary_button.dart';
import 'customer_appointment_details_screen.dart';
import 'customer_booking_screen.dart';

// The customer navigation screen provides the shared bottom navbar.
class CustomerAppointmentsScreen extends StatefulWidget {
  const CustomerAppointmentsScreen({super.key, required this.onDiscover, this.onNewBooking});
  final VoidCallback onDiscover;
  final VoidCallback? onNewBooking;

  @override
  State<CustomerAppointmentsScreen> createState() => _CustomerAppointmentsScreenState();
}

class _CustomerAppointmentsScreenState extends State<CustomerAppointmentsScreen> {
  late final _authChanges = FirebaseAuth.instance.authStateChanges();

  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
    stream: _authChanges,
    builder: (context, snapshot) {
      final user = snapshot.data;
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const SingleChildScrollView(
          padding: EdgeInsets.all(18),
          child: _AppointmentShimmer(),
        );
      }
      if (snapshot.hasError || user == null) {
        return const Center(child: Text('Sign in to view your appointments.'));
      }
      // A different account creates a new list state, not the previous user's history.
      return CustomerAppointmentHistory(key: ValueKey(user.uid), uid: user.uid,
          watchBookings: () => CustomerAppointmentsRepo().watchMyAppointments(user.uid),
          onDiscover: widget.onDiscover, onNewBooking: widget.onNewBooking);
    },
  );
}

class CustomerAppointmentHistory extends StatefulWidget {
  const CustomerAppointmentHistory({super.key, required this.uid, required this.onDiscover,
    required this.watchBookings, this.onNewBooking});
  final Stream<CustomerAppointmentsResult> Function() watchBookings;
  final String uid;
  final VoidCallback onDiscover;
  final VoidCallback? onNewBooking;

  @override
  State<CustomerAppointmentHistory> createState() => _CustomerAppointmentHistoryState();
}

class _CustomerAppointmentHistoryState extends State<CustomerAppointmentHistory> with WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (mounted && state == AppLifecycleState.resumed) setState(() {});
  }

  late Stream<CustomerAppointmentsResult> _bookings;
  late final Timer _clock;
  Timer? _initialWait;
  CustomerAppointmentsResult? _lastResult;
  bool showPast = false;
  Completer<void>? _refresh;
  bool _refreshTimedOut = false;

  @override
  void initState() {
    super.initState();
    _bookings = widget.watchBookings();
    // Avoid an endless shimmer if the first request never returns.
    _initialWait = Timer(const Duration(seconds: 12), () {
      if (mounted) setState(() => _refreshTimedOut = true);
    });
    WidgetsBinding.instance.addObserver(this);
    _clock = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clock.cancel();
    _initialWait?.cancel();
    final refresh = _refresh;
    if (refresh != null && !refresh.isCompleted) {
      refresh.complete();
    }
    super.dispose();
  }

  // Reconnect the existing customer-only stream and wait for server data.
  Future<void> retry() async {
    final pending = _refresh;
    if (pending != null) {
      await pending.future;
      return;
    }
    final refresh = Completer<void>();
    _initialWait?.cancel();
    setState(() {
      _refresh = refresh;
      _refreshTimedOut = false;
      _bookings = widget.watchBookings();
    });
    try {
      await refresh.future.timeout(const Duration(seconds: 12), onTimeout: () {
        if (mounted) {
          setState(() => _refreshTimedOut = true);
        }
      });
    } finally {
      if (!refresh.isCompleted) {
        refresh.complete();
      }
      if (mounted) {
        setState(() => _refresh = null);
      }
    }
  }

  Widget appointmentTab(String label, bool isPast) {
    final selected = showPast == isPast;
    return Expanded(child: Material(color: selected ? AppColors.surface : Colors.transparent,
        borderRadius: BorderRadius.circular(12), child: InkWell(borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() => showPast = isPast), child: Semantics(selected: selected, button: true,
                child: Padding(padding: const EdgeInsets.symmetric(vertical: 14), child: Text(label, textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: selected ? AppColors.primary : AppColors.secondary)))))));
  }

  Widget messageCard(IconData icon, String title, String message, {bool allowBooking = false, bool error = false}) {
    return Container(width: double.infinity, padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(24), border: Border.all(color: AppColors.border)),
        child: Column(children: [
          Container(width: 48, height: 48, decoration: const BoxDecoration(color: AppColors.selected, shape: BoxShape.circle),
              child: Icon(icon, color: AppColors.primary, size: 24)),
          const SizedBox(height: 14), Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.text)),
          const SizedBox(height: 8), Text(message, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.secondary)),
          if (error) ...[const SizedBox(height: 16), PrimaryButton(label: 'Retry', onPressed: _refresh == null ? retry : null)],
          if (!error && !allowBooking)
            TextButton(onPressed: () => setState(() => showPast = false),
                child: const Text('View upcoming appointments')),
          if (allowBooking) ...[
            const SizedBox(height: 18),
            if (widget.onNewBooking != null) ...[PrimaryButton(label: 'Start booking', icon: Icons.add_rounded, height: 48, onPressed: widget.onNewBooking), const SizedBox(height: 8)],
            TextButton(onPressed: widget.onDiscover, child: const Text('Explore shops')),
          ],
        ]));
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    return Container(decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter,
        end: Alignment.bottomCenter, colors: [AppColors.selected, AppColors.background, AppColors.background], stops: [0, 0.48, 1])),
        child: StreamBuilder<CustomerAppointmentsResult>(
          stream: _bookings,
          builder: (context, snapshot) {
            final waiting = snapshot.connectionState == ConnectionState.waiting;
            final hasError = !waiting && snapshot.hasError;
            final connectionError = hasError &&
                CustomerConnection.isConnectionError(snapshot.error);
            final received = snapshot.data;
            // Retain the last list only for a connection failure or retry.
            // Other errors (including permission errors) must not show old data.
            if (!waiting) {
              if (received != null) _lastResult = received;
              if (hasError && !connectionError) _lastResult = null;
              if (received != null || hasError) _initialWait?.cancel();
            }
            final result = received ??
                (connectionError || waiting ? _lastResult : null);
            final fromServer = !waiting && !hasError &&
                received != null && !received.isCached;
            final connectionIssue = connectionError || (_refreshTimedOut && !fromServer);
            final refresh = _refresh;
            if (refresh != null && !refresh.isCompleted && (fromServer || hasError)) {
              refresh.complete();
            }
            final appointments = result == null ? <CustomerAppointment>[] : appointmentsForTab(result.appointments, past: showPast, now: DateTime.now());
            return RefreshIndicator(
              color: AppColors.primary,
              backgroundColor: AppColors.surface,
              onRefresh: retry,
              child: ListView(
                key: PageStorageKey<String>('appointments-${widget.uid}-$showPast'),
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(18, 12, 18, 88 + bottomPadding),
                children: [
                  CustomerPageHeader(
                    title: 'Appointments',
                    eyebrow: 'MY SCHEDULE',
                    action: CustomerHeaderButton(
                      icon: Icons.refresh_rounded,
                      tooltip: 'Refresh appointments',
                      onPressed: _refresh == null ? retry : null,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text('Manage your visits in one place.',
                      style: TextStyle(color: AppColors.secondary, fontSize: 13)),
                  const SizedBox(height: 18),
                  Container(padding: const EdgeInsets.all(4), decoration: BoxDecoration(color: AppColors.avatar.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
                      child: Row(children: [appointmentTab('Upcoming', false), appointmentTab('Past', true)])),
                  const SizedBox(height: 18),
                  if (hasError && !connectionError)
                    messageCard(Icons.error_outline, 'Could not load appointments',
                        'Try refreshing your appointments.', error: true)
                  else if (result == null && connectionIssue)
                    CustomerConnectionCard(
                      message: 'Check your connection to load your appointments.',
                      onRetry: retry,
                      retrying: _refresh != null,
                    )
                  else if (result == null)
                      const _AppointmentShimmer()
                    else ...[
                        if (connectionIssue || result.isCached) ...[
                          CustomerConnectionCard(
                            title: connectionIssue
                                ? 'Connection unavailable'
                                : 'Appointments awaiting confirmation',
                            message: appointments.isEmpty
                                ? 'Connect to confirm your appointment history.'
                                : 'Showing saved appointments. Reconnect to check for updates.',
                            onRetry: retry,
                            retrying: _refresh != null,
                          ),
                          const SizedBox(height: 12),
                        ] else if (_refresh != null && !fromServer) ...[
                          const Text('Refreshing appointments…', style: TextStyle(fontSize: 12, color: AppColors.secondary)),
                          const SizedBox(height: 12),
                        ],
                        if (result.unreadable > 0 && appointments.isNotEmpty)
                          ListTile(
                            leading: const Icon(Icons.info_outline),
                            title: const Text('Some appointments could not be displayed.'),
                            trailing: TextButton(onPressed: _refresh == null ? retry : null,
                                child: const Text('Retry')),
                          ),
                        if (appointments.isEmpty && result.unreadable > 0)
                          messageCard(Icons.info_outline, 'Appointment list incomplete',
                              'Some appointments could not be displayed. Refresh before making another booking.',
                              error: true)
                        else if (appointments.isEmpty && fromServer)
                          messageCard(showPast ? Icons.history_rounded : Icons.calendar_month_outlined,
                              showPast ? 'No past appointments' : 'No upcoming appointments',
                              showPast ? 'Your previous visits will appear here.' : 'Choose a barber and book your next visit.',
                              allowBooking: !showPast)
                        else ...[
                            for (final b in appointments) CustomerAppointmentCard(key: ValueKey(b.id), appointment: b,
                                onRepeat: fromServer && b.canRepeat ? () {
                                  if (FirebaseAuth.instance.currentUser?.uid != b.customerId) return;
                                  Navigator.push(context, MaterialPageRoute(builder: (_) => CustomerBookingScreen(
                                      previousBarberId: b.barberId, previousServiceIds: b.serviceIds)));
                                } : null,
                                onDetails: () {
                                  Navigator.push(context, MaterialPageRoute(builder: (_) => CustomerAppointmentDetailsScreen(appointment: b)));
                                }),
                            if (appointments.isNotEmpty && !showPast && fromServer && widget.onNewBooking != null) PrimaryButton(label: 'New booking', icon: Icons.add_rounded, onPressed: widget.onNewBooking),
                          ],
                      ],
                ],
              ),
            );
          },
        ));
  }
}

// Skeletons follow the shape of the actual appointment cards.
class _AppointmentShimmer extends StatelessWidget {
  const _AppointmentShimmer();

  Widget placeholder(double height, {double? width, double radius = 6}) {
    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }

  Widget appointmentPlaceholder() {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Shimmer.fromColors(
        baseColor: Colors.grey.shade300,
        highlightColor: Colors.grey.shade100,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              placeholder(46, width: 46, radius: 14),
              const SizedBox(width: 12),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  placeholder(15),
                  const SizedBox(height: 6),
                  FractionallySizedBox(
                    widthFactor: 0.65,
                    alignment: Alignment.centerLeft,
                    child: placeholder(11),
                  ),
                ],
              )),
              const SizedBox(width: 12),
              placeholder(24, width: 66, radius: 12),
            ]),
            const SizedBox(height: 14),
            FractionallySizedBox(widthFactor: 0.65, alignment: Alignment.centerLeft, child: placeholder(14)),
            const SizedBox(height: 8),
            FractionallySizedBox(widthFactor: 0.85, alignment: Alignment.centerLeft, child: placeholder(12)),
            const SizedBox(height: 4),
            placeholder(10, width: 100),
            const Divider(height: 24, color: AppColors.border),
            Row(children: [
              placeholder(17, width: 65),
              const Spacer(),
              placeholder(13, width: 85),
            ]),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading appointments',
      child: ExcludeSemantics(
        child: Column(children: [
          for (int i = 0; i < 3; i++) appointmentPlaceholder(),
        ]),
      ),
    );
  }
}
