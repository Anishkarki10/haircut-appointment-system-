import 'package:flutter/material.dart';
import 'package:haircut_appointment_booking_system/constants/shared/app_colors.dart';
import 'package:haircut_appointment_booking_system/model/barber_schedule_model.dart';

// Choose any available barber or a named team member.
class CustomerBookingBarberChips extends StatelessWidget {
  const CustomerBookingBarberChips({super.key, required this.team,
    required this.chosenBarber, required this.onChanged});
  final List<SalonBarber> team;
  final SalonBarber? chosenBarber;
  final ValueChanged<SalonBarber?> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget chip(String label, SalonBarber? barber) {
      final active = chosenBarber?.chair == barber?.chair;
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          avatar: barber == null
              ? Icon(Icons.groups_outlined, size: 18, color: active ? Colors.white : AppColors.primary)
              : null,
          showCheckmark: false,
          selected: active,
          selectedColor: AppColors.primary,
          backgroundColor: AppColors.selected,
          labelStyle: TextStyle(color: active ? Colors.white : AppColors.text, fontWeight: FontWeight.w600),
          side: BorderSide(color: active ? AppColors.primary : AppColors.border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          onSelected: (_) => onChanged(barber),
        ),
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Choose a barber', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.text)),
      const SizedBox(height: 4),
      const Text('Pick who cuts your hair, or take the first free barber.',
          style: TextStyle(fontSize: 12, color: AppColors.secondary)),
      const SizedBox(height: 10),
      SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
        chip('Any barber', null),
        for (final b in team) chip(b.name, b),
      ])),
      const SizedBox(height: 18),
    ]);
  }
}
