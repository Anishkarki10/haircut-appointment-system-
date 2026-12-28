// Contains the appointment summary, services, notes and booking confirmation cards.
import 'package:flutter/material.dart';
import 'package:haircut_appointment_booking_system/constants/shared/app_colors.dart';
import 'package:haircut_appointment_booking_system/constants/shared/service_catalog.dart';
import 'package:haircut_appointment_booking_system/model/barber_schedule_model.dart';
import 'package:haircut_appointment_booking_system/model/shared/booking_slot.dart';
import 'package:haircut_appointment_booking_system/model/shared/appointment.dart';
import 'package:haircut_appointment_booking_system/utils/customer/booking/customer_booking_labels.dart';
import 'package:haircut_appointment_booking_system/widgets/customer/booking/customer_booking_layout.dart';

Widget _iconTile(IconData icon) => Container(
  width: 38,
  height: 38,
  decoration: BoxDecoration(
    color: AppColors.avatar,
    borderRadius: BorderRadius.circular(12),
  ),
  child: Icon(icon, size: 19, color: AppColors.primary),
);

Widget _detail(IconData icon, String label, String value) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 7),
  child: Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      _iconTile(icon),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
            const SizedBox(height: 4),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.text)),
          ],
        ),
      ),
    ],
  ),
);


class CustomerBookingAppointmentDetails extends StatelessWidget {
  const CustomerBookingAppointmentDetails({super.key, required this.slot});
  final CustomerBookingSlot slot;

  @override
  // Reuse CustomerBookingPanel from customer_booking_layout.dart.
  Widget build(BuildContext context) => CustomerBookingPanel(step: 3, child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      // Reuse CustomerBookingHeading from customer_booking_layout.dart.
      const CustomerBookingHeading(text: 'Appointment details', fontSize: 17),
      const SizedBox(height: 8),
      _detail(Icons.storefront_outlined, 'Barbershop', slot.barber.name),
      // The barber the customer picked, if any (named barbers).
      _detail(Icons.person_outline, 'Barber', slot.chosenBarber?.name ??
          (slot.namedTeam ? 'First free barber'
              : slot.barber.barberName.isEmpty ? slot.barber.name : slot.barber.barberName)),
      _detail(Icons.location_on_outlined, 'Address', slot.barber.address),
      const Divider(color: AppColors.border),
      _detail(Icons.calendar_today_outlined, 'Date', BarberScheduleModel.dateKey(slot.date)),
      _detail(Icons.schedule, 'Time (Nepal)',
          '${timeLabel(slot.startMinute)} – ${timeLabel(slot.endMinute)}'),
    ],
  ));
}
class CustomerBookingServicesDetails extends StatelessWidget {
  const CustomerBookingServicesDetails({super.key, required this.draft,
    required this.editing, required this.keepsPrice, required this.totalPrice});
  final CustomerSlotDraft draft;
  final CustomerAppointment? editing;
  final bool keepsPrice;
  final int totalPrice;

  @override
  Widget build(BuildContext context) => CustomerBookingPanel(step: 3, child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const CustomerBookingHeading(text: 'Selected services', fontSize: 17),
      const SizedBox(height: 8),
      if (keepsPrice) ...[
        Text(editing!.serviceLabel,
            style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.text)),
        const SizedBox(height: 6),
        const Text('Your original price and duration are unchanged.',
            style: TextStyle(fontSize: 12, color: AppColors.secondary)),
      ] else for (final service in draft.services)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _iconTile(Icons.content_cut),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(service.name, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.text)),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        Text('${draft.slot.barber.minutesOf(service)} min', style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
                        Text(formatRupees(draft.slot.barber.priceOf(service)),
                            style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.primary)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      const Divider(color: AppColors.border),
      const SizedBox(height: 5),
      Text('Service duration: ${draft.minutes} min'),
      const SizedBox(height: 5),
      Text('Reserved time: ${reservedMinutesFor(draft.minutes)} min',
          style: const TextStyle(color: AppColors.secondary, fontSize: 12)),
      const SizedBox(height: 14),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.avatar,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 6,
          children: [
            const Text('Total price', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.primary)),
            Text(formatRupees(totalPrice), style: const TextStyle(fontSize: 22,
                color: AppColors.primary, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
      if (keepsPrice) ...[
        const SizedBox(height: 6),
        const Text('Same price as when you booked.',
            style: TextStyle(fontSize: 12, color: AppColors.secondary)),
      ],
    ],
  ));
}
class CustomerBookingSuccessCard extends StatelessWidget {
  const CustomerBookingSuccessCard({super.key, required this.editing, required this.savedId});
  final bool editing;
  final String savedId;

  @override
  Widget build(BuildContext context) => CustomerBookingPanel(step: 3, child: Column(
    children: [
      const SizedBox(height: 4),
      Container(
        width: 76,
        height: 76,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF50906C), AppColors.primary],
          ),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: const [
            BoxShadow(color: Color(0x20235F46), blurRadius: 16, offset: Offset(0, 5)),
          ],
        ),
        child: const Icon(Icons.check_rounded, color: Colors.white, size: 40),
      ),
      const SizedBox(height: 14),
      Text(
        !editing ? 'Booking confirmed!' : 'Appointment updated',
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.text),
      ),
      const SizedBox(height: 8),
      Text(
        !editing
            ? 'Your appointment has been reserved.'
            : 'Your appointment has been updated. Edit any old calendar event manually.',
        textAlign: TextAlign.center,
        style: const TextStyle(color: AppColors.secondary),
      ),
      const SizedBox(height: 16),
      const Divider(color: AppColors.border),
      const SizedBox(height: 8),
      const Text('Booking reference', style: TextStyle(fontSize: 12, color: AppColors.secondary)),
      const SizedBox(height: 5),
      SelectableText(savedId, textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primary)),
    ],
  ));
}
class CustomerBookingNotes extends StatelessWidget {
  const CustomerBookingNotes({super.key, required this.notesController,
    required this.onChanged, required this.enabled, required this.submitted});
  final TextEditingController notesController;
  final VoidCallback onChanged;
  final bool enabled, submitted;

  @override
  Widget build(BuildContext context) => CustomerBookingPanel(step: 3, child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const CustomerBookingHeading(text: 'Notes for your barber', fontSize: 17),
      const SizedBox(height: 4),
      const Text('Optional · Share any preferences for your visit.',
          style: TextStyle(fontSize: 12, color: AppColors.secondary)),
      const SizedBox(height: 12),
      TextField(
        controller: notesController,
        onChanged: (_) => onChanged(),
        buildCounter: (context, {required currentLength, required isFocused, required maxLength}) {
          final used = notesController.text.trim().length;
          return Text('$used / 500', style: TextStyle(
            color: used > 500 ? AppColors.danger : AppColors.secondary,
          ));
        },
        enabled: enabled,
        maxLines: 3,
        maxLength: 500,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          hintText: 'Any preferences for your visit?',
          filled: true,
          fillColor: AppColors.surface,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.primary)),
        ),
      ),
      if (submitted) const Text('Notes are kept unchanged when retrying this booking.',
          style: TextStyle(fontSize: 12, color: AppColors.secondary)),
    ],
  ));
}
class CustomerBookingError extends StatelessWidget {
  const CustomerBookingError({super.key, required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.dangerLight,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.error_outline, color: AppColors.danger, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(message, style: const TextStyle(color: AppColors.danger))),
      ],
    ),
  );
}
class CustomerBookingReviewHeader extends StatelessWidget {
  const CustomerBookingReviewHeader({super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(children: List.generate(3, (index) => Expanded(child: Container(
        height: 4,
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(4)),
      )))),
      const SizedBox(height: 12),
      const Text('Check your details before confirming.', style: TextStyle(color: AppColors.secondary)),
    ],
  );
}
