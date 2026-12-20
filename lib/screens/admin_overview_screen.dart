import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/admin_colors.dart';
import '../viewmodel/admin_dashboard_view_model.dart';
import '../widgets/admin_bookings_chart.dart';
import '../widgets/admin_header.dart';
import '../widgets/admin_stat_card.dart';

class AdminOverviewScreen extends StatefulWidget {
  const AdminOverviewScreen({super.key});

  @override
  State<AdminOverviewScreen> createState() => _AdminOverviewScreenState();
}

class _AdminOverviewScreenState extends State<AdminOverviewScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AdminDashboardViewModel>().load();
    });
  }

  // 12500 -> 12,500
  String formatCount(int value) {
    final digits = value.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  Widget sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: AdminColors.text,
      ),
    );
  }

  // Total bookings, registered shops and users side by side.
  Widget buildStats(AdminDashboardViewModel vm) {
    final stats = vm.stats;
    String value(int count) => vm.loaded ? formatCount(count) : '–';
    return SizedBox(
      height: 112,
      child: Row(
        children: [
          Expanded(
            child: AdminStatCard(
              icon: Icons.calendar_month_outlined,
              value: value(stats.totalBookings),
              label: 'Bookings',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: AdminStatCard(
              icon: Icons.storefront_outlined,
              value: value(stats.registeredShops),
              label: 'Shops',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: AdminStatCard(
              icon: Icons.people_outline,
              value: value(stats.registeredUsers),
              label: 'Users',
            ),
          ),
        ],
      ),
    );
  }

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
    final vm = context.watch<AdminDashboardViewModel>();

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

                  buildStats(vm),

                  const SizedBox(height: 24),

                  sectionTitle('Bookings this week'),

                  const SizedBox(height: 10),

                  AdminBookingsChart(days: vm.week),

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