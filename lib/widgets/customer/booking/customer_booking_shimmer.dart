// Displays placeholders while the booking service information loads.
import 'package:flutter/material.dart';
import 'package:haircut_appointment_booking_system/constants/app_colors.dart';
import 'package:shimmer/shimmer.dart';
import 'package:haircut_appointment_booking_system/widgets/customer/booking/customer_booking_layout.dart';

class CustomerBookingShimmer extends StatelessWidget {
  const CustomerBookingShimmer({super.key, this.services = false});
  final bool services;

  // Draws one loading placeholder.
  Widget placeholder(double height, {double? width}) => Container(
    height: height,
    width: width,
    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(8)),
  );

  @override
  Widget build(BuildContext context) => Semantics(
    label: services ? 'Loading barber and service options' : 'Loading available appointment times',
    child: ExcludeSemantics(
      child: Column(children: [
        for (int i = 0; i < 4; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            // Reuse CustomerBookingPanel from customer_booking_layout.dart.
            child: CustomerBookingPanel(
              step: services ? 1 : 2,
              child: Shimmer.fromColors(
                baseColor: AppColors.shimmerBase,
                highlightColor: AppColors.shimmerHighlight,
                child: Row(children: [
                  placeholder(services && i == 0 ? 48 : 38,
                    width: services && i == 0 ? 48 : 38),
                  SizedBox(width: services ? 12 : 10),
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      placeholder(12),
                      const SizedBox(height: 8),
                      FractionallySizedBox(widthFactor: 0.65, child: placeholder(10)),
                    ],
                  )),
                  SizedBox(width: services ? 12 : 8),
                  placeholder(22, width: 22),
                ]),
              ),
            ),
          ),
      ]),
    ),
  );
}
