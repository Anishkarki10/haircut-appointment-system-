// Used by Customer · Bookings.
// Shows upcoming and past visits and opens the service picker for a new booking.
// Displays upcoming and past appointments for the signed-in customer.
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../widgets/customer/booking/customer_appointment_shimmer.dart';
import '../../widgets/customer/booking/customer_appointment_history_widgets.dart';
import '../../constants/app_colors.dart';
import '../../model/appointment.dart';
import '../../repo/customer_appointments_repo.dart';
import '../../utils/customer/customer_connection.dart';
import '../../widgets/customer/booking/customer_appointment_card.dart';
import '../../widgets/customer/navigation_and_layout/customer_connection_card.dart';
import '../../widgets/customer/navigation_and_layout/customer_page_header.dart';
import '../../widgets/shared/primary_button.dart';
import 'booking/customer_appointment_details_screen.dart';
import 'booking/customer_booking_service_screen.dart';

// Discover keeps the bottom bar visible when the customer opens Bookings.
class CustomerBookingScreen extends StatefulWidget {
  const CustomerBookingScreen({super.key, required this.onDiscover, this.onNewBooking});
  final VoidCallback onDiscover;
  final VoidCallback? onNewBooking;

  @override
  State<CustomerBookingScreen> createState() => _CustomerBookingScreenState();
}

class _CustomerBookingScreenState extends State<CustomerBookingScreen> {
  // When the account changes, listen to appointments for the new customer.
  late final _authChanges = FirebaseAuth.instance.authStateChanges();

  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
    stream: _authChanges,
    builder: (context, snapshot) {
      final user = snapshot.data;
      // Show the loading state until the first result arrives.
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const SingleChildScrollView(
          padding: EdgeInsets.all(18),
          // Reuse CustomerAppointmentShimmer from customer_appointment_shimmer.dart.
          child: CustomerAppointmentShimmer(),
        );
      }
      if (snapshot.hasError || user == null) {
        return const Center(child: Text('Sign in to view your appointments.'));
      }
      // A different account creates a new list state, not the previous user's history.
      return CustomerAppointmentHistory(key: ValueKey(user.uid), uid: user.uid,
          // Reuse CustomerAppointmentsRepo from customer_appointments_repo.dart.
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
    // Set up the initial data or controller when this screen opens.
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

  // Uses the same message card for empty and failed booking lists.
  Widget messageCard(IconData icon, String title, String message,
      {bool allowBooking = false, bool error = false}) {
    // Reuse CustomerAppointmentMessageCard from customer_appointment_history_widgets.dart.
    return CustomerAppointmentMessageCard(
      icon: icon, title: title, message: message,
      allowBooking: allowBooking, error: error,
      onRetry: _refresh == null ? retry : null,
      onUpcoming: () => setState(() => showPast = false),
      onDiscover: widget.onDiscover, onNewBooking: widget.onNewBooking,
    );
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
                // Use the shared CustomerConnection helper from customer_connection.dart.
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
            // Keep the existing pull-to-refresh action for this page.
            return RefreshIndicator(
              color: AppColors.primary,
              backgroundColor: AppColors.surface,
              onRefresh: retry,
              child: ListView(
                key: PageStorageKey<String>('appointments-${widget.uid}-$showPast'),
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(18, 12, 18, 88 + bottomPadding),
                children: [
                  // Reuse CustomerPageHeader from customer_page_header.dart.
                  const CustomerPageHeader(
                    title: 'Appointments',
                    eyebrow: 'MY SCHEDULE',
                  ),
                  const SizedBox(height: 8),
                  const Text('Manage your visits in one place.',
                      style: TextStyle(color: AppColors.secondary, fontSize: 13)),
                  const SizedBox(height: 18),
                  // Reuse CustomerAppointmentTabs from customer_appointment_history_widgets.dart.
                  CustomerAppointmentTabs(showPast: showPast, onChanged: (past) => setState(() => showPast = past)),
                  const SizedBox(height: 18),
                  if (hasError && !connectionError)
                    messageCard(Icons.error_outline, 'Could not load appointments',
                        'Try refreshing your appointments.', error: true)
                  else if (result == null && connectionIssue)
                    // Reuse CustomerConnectionCard from customer_connection_card.dart.
                    CustomerConnectionCard(
                      message: 'Check your connection to load your appointments.',
                      onRetry: retry,
                      retrying: _refresh != null,
                    )
                  else if (result == null)
                      const CustomerAppointmentShimmer()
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
                                  // Reuse CustomerBookingServiceScreen from customer_booking_service_screen.dart.
                                  Navigator.push(context, MaterialPageRoute(builder: (_) => CustomerBookingServiceScreen(
                                      previousBarberId: b.barberId, previousServiceIds: b.serviceIds)));
                                } : null,
                                onDetails: () {
                                  // Reuse CustomerAppointmentDetailsScreen from customer_appointment_details_screen.dart.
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
