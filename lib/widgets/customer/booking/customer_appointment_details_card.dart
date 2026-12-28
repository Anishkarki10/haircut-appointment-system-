// Displays appointment information, cancellation details and loading or error states.
import 'package:flutter/material.dart';
import 'package:haircut_appointment_booking_system/constants/shared/app_colors.dart';
import 'package:haircut_appointment_booking_system/constants/shared/service_catalog.dart';
import 'package:haircut_appointment_booking_system/model/shared/appointment.dart';
import 'package:haircut_appointment_booking_system/widgets/shared/primary_button.dart';

// Read-only details. Editing and cancellation stay in the screen.
class CustomerAppointmentDetailsCard extends StatelessWidget {
  const CustomerAppointmentDetailsCard({super.key, required this.appointment});
  final CustomerAppointment appointment;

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

  @override
  Widget build(BuildContext context) {
    final b = appointment;
    return Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: AppColors.surface,
                  borderRadius: BorderRadius.circular(22), border: Border.all(color: AppColors.border)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    detail(Icons.storefront_outlined, 'Barbershop', b.shopName.isEmpty ? 'Not recorded' : b.shopName),
                    detail(Icons.person_outline, 'Barber', b.barberLabel),
                    detail(Icons.calendar_today_outlined, 'Date', b.dateLabel),
                    detail(Icons.schedule, 'Time (Nepal)', b.timeLabel),
                    detail(Icons.content_cut, 'Services', b.serviceLabel),
                    detail(Icons.timelapse, 'Duration', '${b.durationMinutes} min'),
                    detail(Icons.notes_rounded, 'Your notes', b.notes.trim().isEmpty ? 'No notes added' : b.notes),
                    const Divider(color: AppColors.border),
                    Row(children: [const Expanded(child: Text('Booked total', style: TextStyle(fontWeight: FontWeight.w600))),
                      Text(formatRupees(b.price), style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700, color: AppColors.primary))]),
                  ]));
  }
}

class CustomerAppointmentCancellationCard extends StatelessWidget {
  const CustomerAppointmentCancellationCard({super.key, required this.appointment});
  final CustomerAppointment appointment;

  @override
  Widget build(BuildContext context) {
    final b = appointment;
    return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: const Color(0xFFFDECEA), borderRadius: BorderRadius.circular(14)),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(b.cancelledByAdmin ? Icons.support_agent_outlined : Icons.storefront_outlined,
                        size: 20, color: const Color(0xFFB3261E)),
                    const SizedBox(width: 10),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(b.cancelledByAdmin
                          ? 'KapalTime cancelled this appointment'
                          : 'The salon cancelled this appointment',
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.text)),
                      if (b.cancelReason.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text('Reason: ${b.cancelReason}', style: const TextStyle(fontSize: 13, color: AppColors.secondary)),
                      ],
                    ])),
                  ]),
                );
  }
}

class CustomerAppointmentStatusContent extends StatelessWidget {
  const CustomerAppointmentStatusContent({super.key, required this.signedIn,
    required this.loadError, required this.unavailable, this.onRetry});
  final bool signedIn, loadError, unavailable;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    if (signedIn && !loadError && !unavailable) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }
    return ListView(padding: const EdgeInsets.all(24), children: [
      const SizedBox(height: 32),
      Icon(loadError ? Icons.cloud_off_outlined : Icons.event_busy_outlined,
          size: 42, color: AppColors.secondary),
      const SizedBox(height: 16),
      Text(!signedIn ? 'Sign in to view this appointment.' :
      loadError ? 'Could not load appointment details.' : 'Appointment unavailable.',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 16, color: AppColors.text)),
      if (signedIn) ...[
        const SizedBox(height: 16),
        // Reuse PrimaryButton from primary_button.dart.
        PrimaryButton(label: 'Retry', onPressed: onRetry),
      ],
    ]);
  }
}
