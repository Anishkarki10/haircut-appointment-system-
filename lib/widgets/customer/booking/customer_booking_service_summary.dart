import 'package:flutter/material.dart';
import 'package:haircut_appointment_booking_system/constants/shared/app_colors.dart';
import 'package:haircut_appointment_booking_system/constants/shared/service_catalog.dart';
import 'package:haircut_appointment_booking_system/widgets/shared/primary_button.dart';
import 'package:haircut_appointment_booking_system/model/customer/booking/customer_booking_selection.dart';
import 'package:haircut_appointment_booking_system/utils/customer/booking/customer_booking_labels.dart';
import 'package:haircut_appointment_booking_system/widgets/customer/booking/customer_booking_layout.dart';

class CustomerBookingServiceSummary extends StatelessWidget {
  const CustomerBookingServiceSummary({super.key, required this.selection, this.onContinue});
  final CustomerBookingSelection selection;
  final VoidCallback? onContinue;

  @override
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
            PrimaryButton(label: 'Choose date & time', icon: Icons.arrow_forward_rounded,
                onPressed: onContinue),
          ],
        ),
  );
}
