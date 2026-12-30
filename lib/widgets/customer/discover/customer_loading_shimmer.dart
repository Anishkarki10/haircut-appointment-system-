// Displays placeholder shop cards while the Discover results load.
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../../constants/app_colors.dart';

// Match the size and shape of the real Discover shop cards.
class LoadingShimmer extends StatelessWidget {
  const LoadingShimmer({super.key});

  // Draws one loading placeholder.
  Widget placeholder({
    required double height,
    double? width,
    double radius = 6,
  }) {
    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }

  // Draws the shop card loading placeholder.
  Widget shopPlaceholder() {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Shimmer.fromColors(
        baseColor: AppColors.shimmerBase,
        highlightColor: AppColors.shimmerHighlight,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            placeholder(width: 94, height: 126, radius: 15),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: placeholder(height: 16)),
                      const SizedBox(width: 12),
                      placeholder(width: 36, height: 36, radius: 18),
                    ],
                  ),
                  const SizedBox(height: 5),
                  placeholder(height: 12),
                  const SizedBox(height: 7),
                  FractionallySizedBox(
                    widthFactor: 0.65,
                    alignment: Alignment.centerLeft,
                    child: placeholder(height: 10),
                  ),
                  const SizedBox(height: 7),
                  FractionallySizedBox(
                    widthFactor: 0.5,
                    alignment: Alignment.centerLeft,
                    child: placeholder(height: 10),
                  ),
                  const SizedBox(height: 8),
                  placeholder(width: 88, height: 25, radius: 10),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading barber shops',
      child: ExcludeSemantics(
        child: Column(
          children: [
            for (int i = 0; i < 3; i++) shopPlaceholder(),
          ],
        ),
      ),
    );
  }
}
