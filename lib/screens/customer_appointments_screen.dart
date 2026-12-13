import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../model/customer_appointment.dart';
import '../repo/customer_appointments_repo.dart';
import '../widgets/customer_appointment_card.dart';
import '../widgets/primary_button.dart';
import 'customer_appointments_detail_screen.dart';

// Discover still owns the logo and the shared glass navigation bar.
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
        return const Center(child: CircularProgressIndicator(color: AppColors.primary));
      }
      if (snapshot.hasError || user == null) {
        return const Center(child: Text('Sign in to view your appointments.'));
      }
      // A different account creates a new list state, not the previous user's history.
      return _AppointmentHistory(key: ValueKey(user.uid), uid: user.uid,
          onDiscover: widget.onDiscover, onNewBooking: widget.onNewBooking);
    },
  );
}

class _AppointmentHistory extends StatefulWidget {
  const _AppointmentHistory({super.key, required this.uid, required this.onDiscover, this.onNewBooking});
  final String uid;
  final VoidCallback onDiscover;
  final VoidCallback? onNewBooking;

  @override
  State<_AppointmentHistory> createState() => _AppointmentHistoryState();
}

class _AppointmentHistoryState extends State<_AppointmentHistory> {
  final _repo = CustomerAppointmentsRepo();
  late Stream<CustomerAppointmentsResult> _bookings;
  late final Timer _clock;
  bool showPast = false;
  int _streamVersion = 0;

  @override
  void initState() {
    super.initState();
    _bookings = _repo.watchMyAppointments(widget.uid);
    _clock = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _clock.cancel();
    super.dispose();
  }

  void retry() => setState(() {
    _bookings = _repo.watchMyAppointments(widget.uid);
    _streamVersion++;
  });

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
          Container(width: 64, height: 64, decoration: BoxDecoration(color: AppColors.selected, borderRadius: BorderRadius.circular(22)),
              child: Icon(icon, color: AppColors.primary, size: 30)),
          const SizedBox(height: 18), Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.text)),
          const SizedBox(height: 8), Text(message, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.secondary)),
          if (error) ...[const SizedBox(height: 16), PrimaryButton(label: 'Retry', onPressed: retry)],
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
          key: ValueKey(_streamVersion), stream: _bookings,
          builder: (context, snapshot) {
            final result = snapshot.data;
            final appointments = result == null ? <CustomerAppointment>[] : appointmentsForTab(result.appointments, past: showPast, now: DateTime.now());
            return ListView(padding: EdgeInsets.fromLTRB(18, 12, 18, 88 + bottomPadding), children: [
              const Text('MY SCHEDULE', style: TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 1.5)),
              const SizedBox(height: 8),
              Row(children: [const Expanded(child: Text('Appointments', style: TextStyle(color: AppColors.text, fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -0.8))),
                IconButton(tooltip: 'Refresh appointments', onPressed: retry, icon: const Icon(Icons.refresh_rounded, color: AppColors.primary))]),
              const SizedBox(height: 6), const Text('Manage your visits in one place.', style: TextStyle(color: AppColors.secondary, fontSize: 13)),
              const SizedBox(height: 22),
              Container(padding: const EdgeInsets.all(4), decoration: BoxDecoration(color: AppColors.avatar.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
                  child: Row(children: [appointmentTab('Upcoming', false), appointmentTab('Past', true)])),
              const SizedBox(height: 18),
              if (snapshot.hasError)
                messageCard(Icons.cloud_off_outlined, 'Could not load appointments', 'Check your connection and try again.', error: true)
              else if (result == null)
                const Center(child: CircularProgressIndicator(color: AppColors.primary))
              else ...[
                  if (result.isCached) ...[
                    const Text('Showing saved data. Waiting for a connection to confirm the latest appointments.', style: TextStyle(fontSize: 12, color: AppColors.secondary)),
                    const SizedBox(height: 12),
                  ],
                  if (appointments.isEmpty)
                    messageCard(showPast ? Icons.history_rounded : Icons.calendar_month_outlined,
                        result.isCached ? 'No cached appointments' : (showPast ? 'No past appointments' : 'No upcoming appointments'),
                        result.isCached ? 'Connect to the internet to confirm your appointment history.' : (showPast ? 'Your previous visits will appear here.' : 'Choose a barber and book your next visit.'),
                        allowBooking: !showPast)
                  else ...[
                    for (final b in appointments) CustomerAppointmentCard(appointment: b, onDetails: () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => CustomerAppointmentDetailsScreen(appointment: b)));
                    }),
                    if (!showPast && widget.onNewBooking != null) PrimaryButton(label: 'New booking', icon: Icons.add_rounded, onPressed: widget.onNewBooking),
                  ],
                ],
            ]);
          },
        ));
  }
}
