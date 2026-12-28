// Displays placeholder appointment cards while history loads.
import 'package:flutter/material.dart';
import 'package:haircut_appointment_booking_system/constants/shared/app_colors.dart';
import 'package:shimmer/shimmer.dart';

// Skeletons follow the shape of the actual appointment cards.
class CustomerAppointmentShimmer extends StatelessWidget {
  const CustomerAppointmentShimmer({super.key});

  // Draws one loading placeholder.
  Widget placeholder(double height, {double? width, double radius = 6}) {
    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }

  // Draws the placeholder version of an appointment card.
  Widget appointmentPlaceholder() {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Shimmer.fromColors(
        baseColor: Colors.grey.shade300,
        highlightColor: Colors.grey.shade100,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              placeholder(46, width: 46, radius: 14),
              const SizedBox(width: 12),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  placeholder(15),
                  const SizedBox(height: 6),
                  FractionallySizedBox(
                    widthFactor: 0.65,
                    alignment: Alignment.centerLeft,
                    child: placeholder(11),
                  ),
                ],
              )),
              const SizedBox(width: 12),
              placeholder(24, width: 66, radius: 12),
            ]),
            const SizedBox(height: 14),
            FractionallySizedBox(widthFactor: 0.65, alignment: Alignment.centerLeft, child: placeholder(14)),
            const SizedBox(height: 8),
            FractionallySizedBox(widthFactor: 0.85, alignment: Alignment.centerLeft, child: placeholder(12)),
            const SizedBox(height: 4),
            placeholder(10, width: 100),
            const Divider(height: 24, color: AppColors.border),
            Row(children: [
              placeholder(17, width: 65),
              const Spacer(),
              placeholder(13, width: 85),
            ]),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading appointments',
      child: ExcludeSemantics(
        child: Column(children: [
          for (int i = 0; i < 3; i++) appointmentPlaceholder(),
        ]),
      ),
    );
  }
}
