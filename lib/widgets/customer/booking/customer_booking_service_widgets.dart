// Displays the service choice card and the selected services summary.
import 'package:flutter/material.dart';
import 'package:haircut_appointment_booking_system/constants/shared/app_colors.dart';
import 'package:haircut_appointment_booking_system/constants/shared/service_catalog.dart';
import 'package:haircut_appointment_booking_system/model/customer/booking/customer_booking_selection.dart';
import 'package:haircut_appointment_booking_system/utils/customer/booking/customer_booking_labels.dart';
import 'package:haircut_appointment_booking_system/widgets/shared/primary_button.dart';
import 'package:haircut_appointment_booking_system/widgets/customer/booking/customer_booking_layout.dart';

// The same card is used for each service in the salon menu.
class CustomerBookingServiceCard extends StatelessWidget {
  const CustomerBookingServiceCard({super.key, required this.selection,
    required this.service, required this.onToggle});
  final CustomerBookingSelection selection;
  final CatalogService service;
  final VoidCallback onToggle;

  // Use the same icon for each service wherever it appears in this menu.
  IconData serviceIcon(String id) {
    switch (id) {
      case 'haircut':
        return Icons.content_cut;
      case 'beard':
      case 'shaving':
        return Icons.face_outlined;
      case 'facial_wash':
      case 'hair_wash':
        return Icons.water_drop_outlined;
      case 'colouring':
        return Icons.palette_outlined;
      case 'styling':
        return Icons.brush_outlined;
      default:
        return Icons.spa_outlined;
    }
  }

  // Only allow combinations that can be performed by a single barber.
  @override
  Widget build(BuildContext context) {
    final selected = selection.serviceIds.contains(service.id);
    final blocked = selection.blockedReason(service.id);
    final enabled = blocked == null;
    final radius = BorderRadius.circular(18);
    final iconColor = enabled ? AppColors.primary : AppColors.secondary;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.surface,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: selected
                  ? const [Color(0xFFF6FAF7), Color(0xFFDCEBE1)]
                  : [AppColors.surface, enabled ? AppColors.selected : AppColors.muted],
            ),
            borderRadius: radius,
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
            ),
          ),
          child: CheckboxListTile(
            value: selected,
            selected: selected,
            onChanged: enabled
                ? (_) => onToggle()
                : null,
            activeColor: AppColors.primary,
            checkColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: radius),
            checkboxShape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
            ),
            controlAffinity: ListTileControlAffinity.trailing,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            secondary: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : AppColors.avatar,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white),
              ),
              child: Icon(serviceIcon(service.id),
                  color: selected ? Colors.white : iconColor, size: 20),
            ),
            title: Text(
              service.name,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: enabled ? AppColors.text : AppColors.secondary,
              ),
            ),
            subtitle: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Wrap(
                  spacing: 10,
                  runSpacing: 3,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    // The chosen salon's price, or "From" the cheapest salon.
                    Text(selection.servicePriceVaries(service)
                        ? 'From ${formatRupees(selection.servicePrice(service))}'
                        : formatRupees(selection.servicePrice(service)),
                        style: TextStyle(fontSize: 13,
                            color: iconColor, fontWeight: FontWeight.w600)),
                    Text(minutesLabel(selection.serviceMinutes(service)),
                        style: const TextStyle(fontSize: 12,
                            color: AppColors.secondary)),
                  ],
                ),
                if (!enabled) ...[
                  const SizedBox(height: 4),
                  Text(blocked,
                      style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
                ],
              ],
            ),
            isThreeLine: !enabled,
          ),
        ),
      ),
    );
  }
}

class CustomerBookingServiceSummary extends StatelessWidget {
  const CustomerBookingServiceSummary({super.key, required this.selection, this.onContinue});
  final CustomerBookingSelection selection;
  final VoidCallback? onContinue;

  @override
  // Reuse CustomerBookingActions from customer_booking_layout.dart.
  Widget build(BuildContext context) => CustomerBookingActions(
    child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 6,
                children: [
                  Text(
                    '${selection.serviceIds.length} selected · ${minutesLabel(selection.totalMinutesRange)}',
                    style: const TextStyle(color: AppColors.secondary, fontSize: 13),
                  ),
                  Text(selection.totalPriceVaries
                      ? 'From ${formatRupees(selection.totalPrice)}'
                      : formatRupees(selection.totalPrice), style: const TextStyle(
                      fontSize: 21, fontWeight: FontWeight.w700, color: AppColors.primary)),
                ],
              ),
            ),
            const SizedBox(height: 10),
            // Reuse PrimaryButton from primary_button.dart.
            PrimaryButton(label: 'Choose date & time', icon: Icons.arrow_forward_rounded,
                onPressed: onContinue),
          ],
        ),
  );
}
