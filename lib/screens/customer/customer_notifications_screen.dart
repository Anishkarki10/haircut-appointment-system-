import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../constants/shared/app_colors.dart';
import '../../model/shared/appointment.dart';
import '../../repo/customer/customer_appointments_repo.dart';
import '../../widgets/shared/review_widgets.dart';
import 'customer_appointment_details_screen.dart';

class CustomerNotice {
  const CustomerNotice(this.id, this.title, this.icon, this.appointment,
      {this.review = false});
  final String id, title;
  final IconData icon;
  final CustomerAppointment appointment;
  final bool review;
}

// These are live appointment updates and reminders, not a historical event log.
// A moved appointment gets a new reminder key. No guessed completion date.
List<CustomerNotice> customerNotices(List<CustomerAppointment> bookings,
    {required bool reminders, required bool changes, required DateTime now}) {
  final result = <CustomerNotice>[];
  final ordered = [...bookings]..sort((a, b) => b.startTime.compareTo(a.startTime));
  for (final b in ordered) {
    final key = '${b.id}:${b.startTime.millisecondsSinceEpoch}';
    if (reminders && b.status == 'confirmed' && b.startTime.isAfter(now) &&
        b.startTime.difference(now) <= const Duration(hours: 24)) {
      result.add(CustomerNotice('$key:reminder', 'Appointment within 24 hours', Icons.alarm_outlined, b));
    }
    if (changes && ['confirmed', 'pending', 'cancelled', 'noShow'].contains(b.status)) {
      final icon = b.status == 'confirmed' ? Icons.event_available :
      b.status == 'pending' ? Icons.hourglass_empty : Icons.event_busy;
      result.add(CustomerNotice('$key:${b.status}',
          b.cancelledBySalon ? 'Booking cancelled by the salon'
              : b.cancelledByAdmin ? 'Booking cancelled by KapalTime'
              : 'Booking ${b.statusLabel.toLowerCase()}', icon, b));
    }
    if (b.status == 'completed') {
      result.add(CustomerNotice('$key:completed', 'Appointment completed', Icons.star_outline_rounded, b, review: true));
    }
  }
  // Upcoming reminders first; recent appointment records next.
  return [...result.where((n) => n.id.endsWith(':reminder')),
    ...result.where((n) => !n.id.endsWith(':reminder'))].take(50).toList();
}

class CustomerNotificationsScreen extends StatefulWidget {
  const CustomerNotificationsScreen({super.key, required this.uid,
    required this.reminders, required this.changes, required this.readIds,
    required this.onRead});
  final String uid;
  final bool reminders, changes;
  final Set<String> readIds;
  final ValueChanged<Set<String>> onRead;
  @override
  State<CustomerNotificationsScreen> createState() => _CustomerNotificationsScreenState();
}

class _CustomerNotificationsScreenState extends State<CustomerNotificationsScreen> {
  final _repo = CustomerAppointmentsRepo();
  late Stream<CustomerAppointmentsResult> _stream;
  late final Set<String> _read = {...widget.readIds};
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    _stream = _repo.watchMyAppointments(widget.uid);
    _clock = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  void markRead(Iterable<String> ids) {
    if (FirebaseAuth.instance.currentUser?.uid != widget.uid) return;
    setState(() => _read.addAll(ids));
    widget.onRead({..._read});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    appBar: AppBar(title: const Text('Notifications'), backgroundColor: AppColors.background),
    body: StreamBuilder<CustomerAppointmentsResult>(stream: _stream,
        builder: (context, snapshot) {
          if (FirebaseAuth.instance.currentUser?.uid != widget.uid) {
            return const Center(child: Text('Sign in to view notifications.'));
          }
          if (snapshot.hasError) {
            return Center(
              child: TextButton(
                onPressed: () => setState(
                      () => _stream = _repo.watchMyAppointments(widget.uid),
                ),
                child: const Text('Could not load notifications. Retry'),
              ),
            );
          }
          final data = snapshot.data;
          if (data == null) return const Center(child: CircularProgressIndicator());
          final notices = customerNotices(data.appointments, reminders: widget.reminders,
              changes: widget.changes, now: DateTime.now());
          return ListView(padding: const EdgeInsets.all(18), children: [
            Row(children: [const Expanded(child: Text('Your booking updates', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700))),
              TextButton(onPressed: notices.isEmpty ? null : () => markRead(notices.map((n) => n.id)), child: const Text('Mark all read'))]),
            const Text('Latest appointment status and reminders. Read status is saved on this device.',
                style: TextStyle(fontSize: 12, color: AppColors.secondary)),
            if (data.isCached) const Padding(padding: EdgeInsets.only(top: 8),
                child: Text('Showing saved data. Connect to confirm the latest updates.', style: TextStyle(color: AppColors.secondary))),
            const SizedBox(height: 12),
            if (notices.isEmpty) const Padding(padding: EdgeInsets.symmetric(vertical: 36),
                child: Center(child: Text('No booking updates yet.'))),
            for (final notice in notices) Card(key: ValueKey(notice.id), elevation: 0,
                color: _read.contains(notice.id) ? AppColors.surface : AppColors.selected,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: AppColors.border)),
                child: Padding(padding: const EdgeInsets.fromLTRB(10, 4, 10, 8), child: Column(children: [
                  ListTile(contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(backgroundColor: AppColors.avatar, child: Icon(notice.icon, color: AppColors.primary)),
                      title: Text(notice.title, style: TextStyle(fontWeight: _read.contains(notice.id) ? FontWeight.w500 : FontWeight.w700)),
                      subtitle: Text('${notice.appointment.shopName.isEmpty ? 'Barbershop' : notice.appointment.shopName}\n${notice.appointment.dateLabel} · ${notice.appointment.timeLabel}'),
                      trailing: _read.contains(notice.id) ? const Icon(Icons.chevron_right) : const Icon(Icons.circle, size: 10, color: AppColors.primary),
                      onTap: () {
                        markRead([notice.id]);
                        Navigator.push(context, MaterialPageRoute(builder: (_) => CustomerAppointmentDetailsScreen(appointment: notice.appointment)));
                      }),
                  if (notice.review && !data.isCached)
                    CustomerReviewAction(key: ValueKey(notice.appointment.id), appointment: notice.appointment),
                ]))),
          ]);
        }),
  );
}