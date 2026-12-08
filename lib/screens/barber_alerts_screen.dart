import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/barber_theme.dart';
import '../model/booking_event.dart';
import '../model/booking_notification_model.dart';
import '../utils/barber_date_format.dart';
import '../viewmodel/notification_viewmodel.dart';
import '../widgets/barber_badge.dart';
import '../widgets/barber_heading.dart';
import '../widgets/barber_top_bar.dart';


class BarberAlertsScreen extends StatelessWidget {
  const BarberAlertsScreen({super.key});

  void _open(BuildContext context, NotificationViewModel vm, BookingNotificationModel n) {
    vm.markRead(n.id);
    Navigator.of(context).pop(n.bookingId);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<NotificationViewModel>();
    final unread = vm.notifications.where((n) => !n.isRead).toList();
    final earlier = vm.notifications.where((n) => n.isRead).toList();

    return Scaffold(
      backgroundColor: BarberColors.paper,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 40),
          children: [
            BarberTopBar(
              title: 'Alerts',
              action: unread.isEmpty
                  ? null
                  : IconButton(
                tooltip: 'Mark all as read',
                icon: const Icon(Icons.done_all, color: BarberColors.green),
                onPressed: vm.markAllRead,
              ),
            ),
            if (vm.notifications.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 60),
                child: Column(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: const BoxDecoration(color: BarberColors.mint, shape: BoxShape.circle),
                      child: const Icon(Icons.notifications_none_rounded, color: BarberColors.green),
                    ),
                    const SizedBox(height: 14),
                    Text('No alerts yet', style: barberText(16, weight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    Text(
                      'New booking requests and cancellations\nwill show up here.',
                      textAlign: TextAlign.center,
                      style: barberText(13, color: BarberColors.muted, height: 1.5),
                    ),
                  ],
                ),
              ),
            if (unread.isNotEmpty) ...[
              BarberSectionRow('New', trailing: BarberBadge('${unread.length}', tone: BarberTone.green)),
              for (final n in unread) _AlertTile(n, onTap: () => _open(context, vm, n)),
            ],
            if (earlier.isNotEmpty) ...[
              const BarberSectionRow('Earlier'),
              for (final n in earlier) _AlertTile(n, onTap: () => _open(context, vm, n)),
            ],
          ],
        ),
      ),
    );
  }
}

class _AlertTile extends StatelessWidget {
  const _AlertTile(this.n, {required this.onTap});
  final BookingNotificationModel n;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cancelled = n.type == BookingEventType.cancelledByCustomer;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: n.isRead ? Colors.white : BarberColors.soft,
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
                  decoration: BoxDecoration(
                    color: cancelled ? const Color(0xFFF9E5E3) : BarberColors.mint,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    cancelled ? Icons.event_busy_outlined : Icons.notifications_active_outlined,
                    size: 20,
                    color: cancelled ? BarberColors.red : BarberColors.green,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              n.title,
                              style: barberText(14, weight: n.isRead ? FontWeight.w700 : FontWeight.w800),
                            ),
                          ),
                          Text(_timeAgo(n.createdAt), style: barberText(11, color: BarberColors.muted)),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(n.message, style: barberText(12, color: BarberColors.muted, height: 1.4)),
                    ],
                  ),
                ),
                if (!n.isRead)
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

  static String _timeAgo(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return 'Just now';
    if (d.inMinutes < 60) return '${d.inMinutes} min ago';
    if (d.inHours < 24) return '${d.inHours} h ago';
    return formatHhMm(t);
  }
}
