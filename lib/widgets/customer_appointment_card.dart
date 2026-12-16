import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/service_catalog.dart';
import '../model/customer_appointment.dart';
import 'customer_review_widgets.dart';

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
  const CustomerAppointmentCard({super.key, required this.appointment, required this.onDetails});
  final CustomerAppointment appointment;
  final VoidCallback onDetails;

  @override
  Widget build(BuildContext context) {
    final b = appointment;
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
                Text(b.barberName.isEmpty ? 'Barber' : b.barberName, style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
              ])),
              CustomerAppointmentStatus(appointment: b),
            ]),
            const SizedBox(height: 14),
            Text(b.serviceLabel, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text('${b.dateLabel} · ${b.timeLabel}', style: const TextStyle(fontSize: 13, color: AppColors.secondary)),
            const SizedBox(height: 4),
            Text('${b.durationMinutes} min · Nepal time', style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
            const Divider(height: 24, color: AppColors.border),
            Row(children: [
              Expanded(child: Text(formatRupees(b.price), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.primary))),
              const Text('View details', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primary)),
              const Icon(Icons.chevron_right_rounded, color: AppColors.primary),
            ]),
            if (b.status == 'completed') ...[
              const SizedBox(height: 12),
              CustomerReviewAction(key: ValueKey(b.id), appointment: b),
            ],
          ]),
        )),
      ),
    );
  }
}