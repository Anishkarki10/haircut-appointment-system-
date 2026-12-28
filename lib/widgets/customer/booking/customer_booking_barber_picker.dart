// Displays a shop picker and the shop cards used in it.
import 'package:flutter/material.dart';
import 'package:haircut_appointment_booking_system/constants/shared/app_colors.dart';
import 'package:haircut_appointment_booking_system/model/shared/shop_model.dart';
import 'package:haircut_appointment_booking_system/model/customer/booking/customer_booking_selection.dart';
import 'package:haircut_appointment_booking_system/widgets/shared/shop_photo.dart';
import 'package:haircut_appointment_booking_system/utils/customer/booking/customer_booking_labels.dart';
import 'package:haircut_appointment_booking_system/widgets/customer/booking/customer_booking_layout.dart';

// The barber photo is used in the selected card and the picker.
Widget shopImage(ShopModel shop, double size) => ClipRRect(
    borderRadius: BorderRadius.circular(12),
    child: SizedBox(width: size, height: size, child: ShopPhoto(shop: shop)),
  );

class CustomerBookingBarberPicker extends StatelessWidget {
  const CustomerBookingBarberPicker({super.key, required this.selection});
  final CustomerBookingSelection selection;

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.62,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
            children: [
              // Reuse CustomerBookingHeading from customer_booking_layout.dart.
              const CustomerBookingHeading(text: 'Choose a barber'),
              const SizedBox(height: 6),
              const Text('Only barbers offering all your selected services can be chosen.',
                  style: TextStyle(fontSize: 13, color: AppColors.secondary)),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.groups_outlined, color: AppColors.primary),
                title: const Text('Any available barber'),
                subtitle: const Text('Find a suitable barber when choosing a time'),
                trailing: Icon(selection.barberId == null
                    ? Icons.check_circle : Icons.radio_button_unchecked,
                    color: AppColors.primary),
                onTap: () => Navigator.pop(context, ''),
              ),
              const Divider(color: AppColors.border),
              for (final barber in selection.barbers)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  enabled: selection.offersSelection(barber),
                  leading: shopImage(barber, 44),
                  title: Text(barberLabel(barber)),
                  subtitle: Text(selection.offersSelection(barber)
                      ? '${barber.name} · ${barber.address}'
                      : 'Does not offer all selected services'),
                  trailing: Icon(selection.barberId == barber.placeId
                      ? Icons.check_circle : Icons.radio_button_unchecked,
                      color: selection.offersSelection(barber)
                          ? AppColors.primary : AppColors.disabled),
                  onTap: selection.offersSelection(barber)
                      ? () => Navigator.pop(context, barber.placeId) : null,
                ),
            ],
          ),
        ),
      );
}

class CustomerBookingBarberCard extends StatelessWidget {
  const CustomerBookingBarberCard({super.key, required this.selection, required this.onChooseBarber});
  final CustomerBookingSelection selection;
  final VoidCallback onChooseBarber;

  @override
  Widget build(BuildContext context) {
    final barber = selection.selectedBarber;
    // Reuse CustomerBookingPanel from customer_booking_layout.dart.
    return CustomerBookingPanel(child: Row(
      children: [
        if (barber != null) shopImage(barber, 58) else Container(
          width: 58, height: 58,
          decoration: BoxDecoration(color: AppColors.selected,
              borderRadius: BorderRadius.circular(16)),
          child: const Icon(Icons.groups_outlined, color: AppColors.primary, size: 28),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(barber == null ? 'Any available barber' : barberLabel(barber),
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700,
                    color: AppColors.text)),
            const SizedBox(height: 4),
            Text(barber == null
                ? '${selection.candidateBarbers.length} matching listings'
                : '${barber.name} · ${barber.address}',
                maxLines: 2, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
          ],
        )),
        TextButton(onPressed: selection.barbers.isEmpty ? null : onChooseBarber,
            child: const Text('Change')),
      ],
    ));
  }
}
