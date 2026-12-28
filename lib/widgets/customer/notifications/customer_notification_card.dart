// Displays an inbox notification, its time and read status.
import 'package:flutter/material.dart';
import '../../../constants/shared/app_colors.dart';
import '../../../model/customer/notifications/customer_notification.dart';
import '../../shared/review_widgets.dart';

class CustomerNotificationCard extends StatelessWidget {
  const CustomerNotificationCard({
    super.key, required this.notice, required this.onOpen,
    this.onDismiss, this.onRebook,
  });

  final CustomerNotice notice;
  final VoidCallback? onOpen, onDismiss, onRebook;

  IconData get icon {
    switch (notice.type) {
      case CustomerNotificationType.reminder: return Icons.alarm_outlined;
      case CustomerNotificationType.confirmation: return Icons.event_available_outlined;
      case CustomerNotificationType.change: return Icons.event_busy_outlined;
      case CustomerNotificationType.review: return Icons.star_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: notice.read ? AppColors.surface : AppColors.selected,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Column(children: [
        ListTile(
          onTap: onOpen,
          leading: CircleAvatar(
            backgroundColor: AppColors.avatar,
            child: Icon(icon, color: AppColors.primary),
          ),
          title: Text(notice.title, style: TextStyle(
            fontWeight: notice.read ? FontWeight.w500 : FontWeight.w700,
          )),
          subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SizedBox(height: 4),
            Text(notice.message),
            const SizedBox(height: 6),
            Text('${reviewDateLabel(notice.receivedAt)} · '
                '${TimeOfDay.fromDateTime(notice.receivedAt.toUtc().add(const Duration(hours: 5, minutes: 45))).format(context)}',
                style: const TextStyle(fontSize: 11, color: AppColors.secondary)),
          ]),
          trailing: Icon(notice.read ? Icons.chevron_right : Icons.circle,
              size: notice.read ? 20 : 9, color: AppColors.primary),
        ),
        // Show extra actions only when they are available for this notification.
        if (onDismiss != null || onRebook != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Wrap(alignment: WrapAlignment.end, spacing: 8, children: [
              if (onRebook != null) TextButton(onPressed: onRebook, child: const Text('Rebook')),
              if (onDismiss != null) TextButton(onPressed: onDismiss, child: const Text('Dismiss')),
            ]),
          ),
      ]),
    );
  }
}