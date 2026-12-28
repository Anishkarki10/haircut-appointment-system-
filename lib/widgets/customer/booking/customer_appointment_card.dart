// Displays an appointment summary with the status and available actions.
import 'package:flutter/material.dart';

import '../../../constants/shared/app_colors.dart';
import '../../../constants/shared/service_catalog.dart';
import '../../../model/shared/appointment.dart';
import '../reviews/customer_review_action.dart';

class CustomerAppointmentStatus extends StatelessWidget {
  const CustomerAppointmentStatus({super.key, required this.appointment});
  final CustomerAppointment appointment;

  @override
  Widget build(BuildContext context) {
    final cancelled = appointment.status == 'cancelled' || appointment.status == 'noShow';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: cancelled ? AppColors.dangerLight : AppColors.selected,
          borderRadius: BorderRadius.circular(20)),
      child: Text(appointment.statusLabel, style: TextStyle(fontSize: 11,
          fontWeight: FontWeight.w600, color: cancelled ? AppColors.danger : AppColors.primary)),
    );
  }
}

class CustomerAppointmentCard extends StatelessWidget {
  const CustomerAppointmentCard({super.key, required this.appointment, required this.onDetails, this.onRepeat});
  final CustomerAppointment appointment;
  final VoidCallback onDetails;
  final VoidCallback? onRepeat;

  String? countdown(DateTime now) {
    final b = appointment;
    if (!b.isUpcoming(now)) return null;
    final remaining = b.startTime.difference(now);
    if (remaining <= Duration.zero) return 'Scheduled time in progress';
    if (remaining.inDays > 0) return 'Starts in ${remaining.inDays}d ${remaining.inHours % 24}h';
    if (remaining.inHours > 0) return 'Starts in ${remaining.inHours}h ${remaining.inMinutes % 60}m';
    return 'Starts in ${remaining.inMinutes < 1 ? 1 : remaining.inMinutes} min';
  }

  @override
  Widget build(BuildContext context) {
    final b = appointment;
    final starts = countdown(DateTime.now());
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: AppColors.border)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onDetails, child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(width: 46, height: 46, decoration: BoxDecoration(color: AppColors.selected,
                  borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.storefront_outlined, color: AppColors.primary)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(b.shopName.isEmpty ? 'Barbershop' : b.shopName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                Text(b.barberLabel, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
              ])),
              CustomerAppointmentStatus(appointment: b),
            ]),
            const SizedBox(height: 14),
            Text(b.serviceLabel, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text('${b.dateLabel} · ${b.timeLabel}', style: const TextStyle(fontSize: 13, color: AppColors.secondary)),
            const SizedBox(height: 4),
            Text('${b.durationMinutes} min · Nepal time', style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
            if (starts != null) ...[
              const SizedBox(height: 10),
              Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(
                  color: AppColors.selected, borderRadius: BorderRadius.circular(12)),
                  child: Row(children: [const Icon(Icons.schedule, color: AppColors.primary, size: 18),
                    const SizedBox(width: 8), Expanded(child: Text(starts, style: const TextStyle(
                        fontSize: 13, color: AppColors.primary, fontWeight: FontWeight.w600)))])),
            ],
            const Divider(height: 24, color: AppColors.border),
            Row(children: [
              Expanded(child: Text(formatRupees(b.price), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.primary))),
              const Text('View details', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primary)),
              const Icon(Icons.chevron_right_rounded, color: AppColors.primary),
            ]),
            if (b.status == 'completed') ...[
              const SizedBox(height: 12),
              // Reuse CustomerReviewAction from customer_review_action.dart.
              CustomerReviewAction(key: ValueKey(b.id), appointment: b),
              if (onRepeat != null) ...[
                const SizedBox(height: 8),
                SizedBox(width: double.infinity, child: OutlinedButton.icon(onPressed: onRepeat,
                    icon: const Icon(Icons.replay_rounded), label: const Text('Book again'))),
              ],
            ],
          ]),
        )),
      ),
    );
  }
}
