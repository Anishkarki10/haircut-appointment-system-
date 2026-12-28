// Contains the appointment tabs and the message card used for empty or failed loads.
import 'package:flutter/material.dart';
import 'package:haircut_appointment_booking_system/constants/shared/app_colors.dart';
import 'package:haircut_appointment_booking_system/widgets/shared/primary_button.dart';

// Used by the Upcoming and Past appointment tabs.
class CustomerAppointmentTabs extends StatelessWidget {
  const CustomerAppointmentTabs({super.key, required this.showPast, required this.onChanged});
  final bool showPast;
  final ValueChanged<bool> onChanged;

  // Displays a single appointment tab.
  Widget appointmentTab(String label, bool isPast) {
    final selected = showPast == isPast;
    return Expanded(child: Material(color: selected ? AppColors.surface : Colors.transparent,
        borderRadius: BorderRadius.circular(12), child: InkWell(borderRadius: BorderRadius.circular(12),
            onTap: () => onChanged(isPast), child: Semantics(selected: selected, button: true,
                child: Padding(padding: const EdgeInsets.symmetric(vertical: 14), child: Text(label, textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: selected ? AppColors.primary : AppColors.secondary)))))));
  }

  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(4), decoration: BoxDecoration(color: AppColors.avatar.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
                      child: Row(children: [appointmentTab('Upcoming', false), appointmentTab('Past', true)]));
}

// The same card is used for empty lists and loading errors.
class CustomerAppointmentMessageCard extends StatelessWidget {
  const CustomerAppointmentMessageCard({super.key, required this.icon, required this.title,
    required this.message, required this.onUpcoming, required this.onDiscover,
    this.onNewBooking, this.onRetry, this.allowBooking = false, this.error = false});
  final IconData icon;
  final String title, message;
  final bool allowBooking, error;
  final VoidCallback onUpcoming, onDiscover;
  final VoidCallback? onNewBooking, onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(width: double.infinity, padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(24), border: Border.all(color: AppColors.border)),
        child: Column(children: [
          Container(width: 48, height: 48, decoration: const BoxDecoration(color: AppColors.selected, shape: BoxShape.circle),
              child: Icon(icon, color: AppColors.primary, size: 24)),
          const SizedBox(height: 14), Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.text)),
          const SizedBox(height: 8), Text(message, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.secondary)),
          if (error) ...[const SizedBox(height: 16), PrimaryButton(label: 'Retry', onPressed: onRetry)],
          if (!error && !allowBooking)
            TextButton(onPressed: onUpcoming,
                child: const Text('View upcoming appointments')),
          if (allowBooking) ...[
            const SizedBox(height: 18),
            if (onNewBooking != null) ...[PrimaryButton(label: 'Start booking', icon: Icons.add_rounded, height: 48, onPressed: onNewBooking), const SizedBox(height: 8)],
            TextButton(onPressed: onDiscover, child: const Text('Explore shops')),
          ],
        ]));
  }
}
