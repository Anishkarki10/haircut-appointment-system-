// Displays the date selector and available barber options.
import 'package:flutter/material.dart';
import 'package:haircut_appointment_booking_system/constants/shared/app_colors.dart';
import 'package:haircut_appointment_booking_system/model/barber_schedule_model.dart';
import 'package:haircut_appointment_booking_system/model/shared/booking_slot.dart';
import 'package:haircut_appointment_booking_system/widgets/customer/booking/customer_booking_layout.dart';

class CustomerBookingDatePicker extends StatelessWidget {
  const CustomerBookingDatePicker({super.key, required this.date, required this.today,
    required this.onChanged, required this.onPickDate});
  final DateTime date, today;
  final ValueChanged<DateTime> onChanged;
  final VoidCallback onPickDate;

  // Displays one date option and marks the selected date.
  Widget dateChip(DateTime day) {
    final active = bookingDay(day) == date;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][day.weekday - 1]),
              const SizedBox(height: 4),
              Text('${day.day}', style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
          ),
        ),
        showCheckmark: false,
        selected: active,
        selectedColor: AppColors.primary,
        backgroundColor: AppColors.selected,
        labelStyle: TextStyle(color: active ? Colors.white : AppColors.text),
        side: BorderSide(color: active ? AppColors.primary : AppColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        onSelected: (_) => onChanged(day),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    // Reuse CustomerBookingPanel from customer_booking_layout.dart.
    CustomerBookingPanel(step: 2, child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 4,
            children: [
              Wrap(spacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
                const Icon(Icons.calendar_month_outlined, color: AppColors.primary),
                Text(BarberScheduleModel.dateKey(date),
                    style: const TextStyle(fontWeight: FontWeight.w600)),
              ]),
              TextButton(onPressed: onPickDate, child: const Text('Calendar')),
            ],
          )),
          const SizedBox(height: 12),
          SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
            for (int i = 0; i < 7; i++) dateChip(today.add(Duration(days: i))),
          ])),
  ]);
}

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
