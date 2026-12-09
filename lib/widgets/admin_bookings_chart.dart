import 'package:flutter/material.dart';

import '../constants/admin_colors.dart';

class AdminBookingsChart extends StatelessWidget {
  const AdminBookingsChart({super.key});

  Widget buildBar(String day, double height) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 4,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Container(
              height: height,
              width: double.infinity,
              decoration: const BoxDecoration(
                color: AdminColors.primary,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(5),
                  bottom: Radius.circular(2),
                ),
              ),
            ),

            const SizedBox(height: 8),

            Text(
              day,
              style: const TextStyle(
                fontSize: 10,
                color: AdminColors.secondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 165,
      padding: const EdgeInsets.fromLTRB(
        10, 16, 10, 10,
      ),
      decoration: BoxDecoration(
        color: AdminColors.chartBackground,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          buildBar('M', 65),
          buildBar('T', 90),
          buildBar('W', 78),
          buildBar('T', 112),
          buildBar('F', 104),
          buildBar('S', 58),
          buildBar('S', 47),
        ],
      ),
    );
  }
}