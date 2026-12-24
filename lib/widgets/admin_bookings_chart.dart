import 'package:flutter/material.dart';

import '../constants/admin_colors.dart';
import '../model/admin_stats.dart';

// Bookings per day for the last week. The busiest day fills the chart.
class AdminBookingsChart extends StatelessWidget {
  final List<AdminDayCount> days;
  // US #81: open that day's bookings.
  final ValueChanged<AdminDayCount>? onDayTap;

  const AdminBookingsChart({super.key, required this.days, this.onDayTap});

  static const maxBarHeight = 96.0;

  Widget buildBar(AdminDayCount day, int busiest, {bool today = false}) {
    // Keep a thin bar on empty days so the week still reads as a chart.
    final height = busiest == 0 ? 4.0 : (day.count / busiest * maxBarHeight).clamp(4.0, maxBarHeight);
    return Expanded(
      child: InkWell(
      onTap: onDayTap == null ? null : () => onDayTap!(day),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 4,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              '${day.count}',
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: AdminColors.text,
              ),
            ),

            const SizedBox(height: 4),

            Container(
              height: height,
              width: double.infinity,
              // Today stands out from the rest of the week.
              decoration: BoxDecoration(
                color: today ? AdminColors.darkBlue : AdminColors.primary,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(5),
                  bottom: Radius.circular(2),
                ),
              ),
            ),

            const SizedBox(height: 8),

            Text(
              day.label,
              style: const TextStyle(
                fontSize: 10,
                color: AdminColors.secondary,
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final busiest = days.fold<int>(0, (most, day) => day.count > most ? day.count : most);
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
          for (var i = 0; i < days.length; i++)
            buildBar(days[i], busiest, today: i == days.length - 1),
        ],
      ),
    );
  }
}
