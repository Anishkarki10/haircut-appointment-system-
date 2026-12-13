import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/service_catalog.dart';
import '../model/customer_appointment.dart';
import '../widgets/app_logo.dart';
import '../widgets/customer_appointment_card.dart';
import '../widgets/primary_button.dart';
import 'customer_booking_screen.dart';

class CustomerAppointmentDetailsScreen extends StatelessWidget {
  const CustomerAppointmentDetailsScreen({super.key, required this.appointment});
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
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(backgroundColor: AppColors.background, surfaceTintColor: Colors.transparent,
          foregroundColor: AppColors.text, centerTitle: true, title: const AppLogo(size: 34, showText: false)),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 16, 18, 24), children: [
        const Text('Appointment details', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w700, color: AppColors.text)),
        const SizedBox(height: 8),
        Align(alignment: Alignment.centerLeft, child: CustomerAppointmentStatus(appointment: b)),
        const SizedBox(height: 18),
        Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: AppColors.surface,
            borderRadius: BorderRadius.circular(22), border: Border.all(color: AppColors.border)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              detail(Icons.storefront_outlined, 'Barbershop', b.shopName.isEmpty ? 'Not recorded' : b.shopName),
              detail(Icons.person_outline, 'Barber', b.barberName.isEmpty ? 'Not recorded' : b.barberName),
              detail(Icons.calendar_today_outlined, 'Date', b.dateLabel),
              detail(Icons.schedule, 'Time (Nepal)', b.timeLabel),
              detail(Icons.content_cut, 'Services', b.serviceLabel),
              detail(Icons.timelapse, 'Duration', '${b.durationMinutes} min'),
              detail(Icons.notes_rounded, 'Your notes', b.notes.trim().isEmpty ? 'No notes added' : b.notes),
              const Divider(color: AppColors.border),
              Row(children: [const Expanded(child: Text('Booked total', style: TextStyle(fontWeight: FontWeight.w600))),
                Text(formatRupees(b.price), style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700, color: AppColors.primary))]),
            ])),
        const SizedBox(height: 18),
        const Text('Booking reference', style: TextStyle(fontSize: 12, color: AppColors.secondary)),
        const SizedBox(height: 5), SelectableText(b.id, style: const TextStyle(fontSize: 13, color: AppColors.text)),
        if (b.canRepeat) ...[
          const SizedBox(height: 20),
          const Text('Repeat this visit using the current service menu and a new available time. Previous notes and price are not copied.',
              style: TextStyle(fontSize: 13, color: AppColors.secondary)),
          const SizedBox(height: 12),
          PrimaryButton(label: 'Book again', icon: Icons.replay_rounded, onPressed: () async {
            final confirmed = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => CustomerBookingScreen(
                previousBarberId: b.barberId, previousServiceIds: b.serviceIds)));
            if (confirmed == true && context.mounted) Navigator.pop(context);
          }),
        ],
      ]),
    );
  }
}
