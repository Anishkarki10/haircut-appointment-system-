import 'package:flutter/material.dart';

import '../constants/admin_colors.dart';
import '../widgets/admin_header.dart';

class AdminOverviewScreen extends StatelessWidget {
  const AdminOverviewScreen({super.key});

  // Display today's date.
  String getFormattedDate() {
    final now = DateTime.now();

    const days = [
      'Mon', 'Tue', 'Wed', 'Thu',
      'Fri', 'Sat', 'Sun',
    ];

    const months = [
      'Jan', 'Feb', 'Mar', 'Apr',
      'May', 'Jun', 'Jul', 'Aug',
      'Sep', 'Oct', 'Nov', 'Dec',
    ];

    return '${days[now.weekday - 1]} '
        '${now.day} ${months[now.month - 1]}';
  }

  // Temporary action until navigation is connected.
  void showComingSoon(BuildContext context, String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature coming soon'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AdminHeader(
              onRoleTap: (role) {
                showComingSoon(context, role);
              },
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  const SizedBox(height: 8),

                  const Text(
                    'ADMIN CONSOLE',
                    style: TextStyle(
                      color: AdminColors.primary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                    ),
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    'Overview',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -1.2,
                      color: AdminColors.text,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    getFormattedDate(),
                    style: const TextStyle(
                      fontSize: 14,
                      color: AdminColors.secondary,
                    ),
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}