import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/barber_theme.dart';
import '../model/barber_alert.dart';
import '../model/barber_schedule_model.dart';
import '../viewmodel/barber_alerts_view_model.dart';
import '../viewmodel/shared/user_view_model.dart';
import '../widgets/barber_badge.dart';
import '../widgets/barber_button.dart';
import '../widgets/barber_heading.dart';
import 'barber_appointment_details_screen.dart';

// US36 – booking alerts: new bookings, cancellations and moved bookings
// from customers, newest first.
class BarberBookingAlertsScreen extends StatefulWidget {
  const BarberBookingAlertsScreen({super.key});

  @override
  State<BarberBookingAlertsScreen> createState() => _BarberBookingAlertsScreenState();
}

class _BarberBookingAlertsScreenState extends State<BarberBookingAlertsScreen> {
  // When the alerts were last seen before this visit. Alerts after it stay
  // under "New" while the screen is open, even though opening it marks them
  // all as read for next time.
  DateTime? _seenBefore;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final vm = context.read<BarberAlertsViewModel>();
      final id = context.read<UserViewModel>().users?.id;
      if (id != null) await vm.start(id, upcomingDateKeys());
      if (!mounted) return;
      setState(() => _seenBefore = vm.seenAt);
      await vm.markAllRead();
    });
  }

  void _open(BarberAlert alert) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => BarberAppointmentDetailsScreen(booking: alert.booking, canUpdate: false),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BarberAlertsViewModel>();
    // Anything arriving while the screen is open counts as new too.
    final fresh = vm.alerts.where((a) => (_seenBefore != null && a.at.isAfter(_seenBefore!)) || vm.isUnread(a)).toList();
    final earlier = vm.alerts.where((a) => !fresh.contains(a)).toList();

    return Scaffold(
      backgroundColor: BarberColors.paper,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 40),
          children: [
            SizedBox(
              height: 48,
              child: Row(
                children: [
                  BarberIconButton(
                    icon: Icons.arrow_back,
                    tooltip: 'Go back',
                    onPressed: () => Navigator.maybePop(context),
                  ),
                  Expanded(
                    child: Text('Alerts', textAlign: TextAlign.center, style: barberText(16, weight: FontWeight.w800)),
                  ),
                  const SizedBox(width: 42),
                ],
              ),
            ),
            if (vm.loading && vm.alerts.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 60),
                child: Center(child: Text('Loading alerts...', style: barberText(13, color: BarberColors.muted))),
              )
            else if (vm.error != null && vm.alerts.isEmpty)
              _message(Icons.cloud_off_outlined, "Couldn't load alerts", 'Check your connection and open this page again.')
            else if (vm.alerts.isEmpty)
              _message(Icons.notifications_none_rounded, 'No alerts yet',
                  'New bookings, cancellations and moved bookings\nfrom customers will show up here.')
            else ...[
              if (fresh.isNotEmpty) ...[
                BarberSectionRow('New', trailing: BarberBadge('${fresh.length}', tone: BarberTone.green)),
                for (final a in fresh) _AlertTile(a, fresh: true, onTap: () => _open(a)),
              ],
              if (earlier.isNotEmpty) ...[
                const BarberSectionRow('Earlier'),
                for (final a in earlier) _AlertTile(a, fresh: false, onTap: () => _open(a)),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _message(IconData icon, String title, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 60),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(color: BarberColors.mint, shape: BoxShape.circle),
            child: Icon(icon, color: BarberColors.green),
          ),
          const SizedBox(height: 14),
          Text(title, style: barberText(16, weight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(text, textAlign: TextAlign.center, style: barberText(13, color: BarberColors.muted, height: 1.5)),
        ],
      ),
    );
  }
}

// The next 30 dates in Nepal, today first ('yyyy-MM-dd'), like the Today tab.
List<String> upcomingDateKeys() {
  final now = DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 45));
  return [
    for (var i = 0; i < 30; i++) BarberScheduleModel.dateKey(DateTime(now.year, now.month, now.day + i)),
  ];
}

class _AlertTile extends StatelessWidget {
  const _AlertTile(this.alert, {required this.fresh, required this.onTap});
  final BarberAlert alert;
  final bool fresh;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (icon, color, background) = switch (alert.type) {
      BarberAlert.cancelled => (Icons.event_busy_outlined, BarberColors.red, const Color(0xFFF9E5E3)),
      BarberAlert.moved => (Icons.update, BarberColors.amber, BarberColors.cream),
      _ => (Icons.event_available_outlined, BarberColors.green, BarberColors.mint),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: fresh ? BarberColors.soft : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: BarberColors.line),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: background, shape: BoxShape.circle),
                  child: Icon(icon, size: 20, color: color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(alert.title,
                                style: barberText(14, weight: fresh ? FontWeight.w800 : FontWeight.w700)),
                          ),
                          Text(timeAgo(alert.at), style: barberText(11, color: BarberColors.muted)),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(alert.message, style: barberText(12.5, color: BarberColors.muted, height: 1.4)),
                    ],
                  ),
                ),
                if (fresh)
                  Container(
                    margin: const EdgeInsets.only(left: 10, top: 6),
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(color: BarberColors.green, shape: BoxShape.circle),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// "Just now", "5 min ago", "3 h ago", "Yesterday", or "21 Dec".
String timeAgo(DateTime t, [DateTime? now]) {
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  final d = (now ?? DateTime.now()).difference(t);
  if (d.inMinutes < 1) return 'Just now';
  if (d.inMinutes < 60) return '${d.inMinutes} min ago';
  if (d.inHours < 24) return '${d.inHours} h ago';
  if (d.inHours < 48) return 'Yesterday';
  return '${t.day} ${months[t.month - 1]}';
}
