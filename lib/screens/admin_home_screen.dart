// Admin home for US #88: the bottom navigation bar switches between the
// overview, salon approvals and bookings sections of the admin panel.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/admin_colors.dart';
import '../viewmodel/admin_bookings_view_model.dart';
import '../viewmodel/admin_conflicts_view_model.dart';
import '../viewmodel/admin_dashboard_view_model.dart';
import '../viewmodel/admin_recent_bookings_view_model.dart';
import '../viewmodel/admin_reports_view_model.dart';
import '../viewmodel/registration_review_view_model.dart';
import '../widgets/admin_bottom_navbar.dart';
import 'admin_bookings_screen.dart';
import 'admin_overview_screen.dart';
import 'admin_review_registrations_screen.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key, this.onLogout, this.initialTab = 0});

  final VoidCallback? onLogout;
  final int initialTab;

  static const overviewTab = 0;
  static const approvalsTab = 1;
  static const bookingsTab = 2;

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  late int currentTab = widget.initialTab;
  late final AdminDashboardViewModel dashboard;
  late final AdminBookingsViewModel bookings;
  late final AdminConflictsViewModel conflicts;
  late final AdminRecentBookingsViewModel recent;
  late final AdminReportsViewModel reports;

  @override
  void initState() {
    super.initState();
    dashboard = context.read<AdminDashboardViewModel>();
    bookings = context.read<AdminBookingsViewModel>();
    conflicts = context.read<AdminConflictsViewModel>();
    recent = context.read<AdminRecentBookingsViewModel>();
    reports = context.read<AdminReportsViewModel>();
  }

  // The panel closes on log out, so the next admin never sees old figures.
  @override
  void dispose() {
    dashboard.clear();
    bookings.clear();
    conflicts.clear();
    recent.clear();
    reports.clear();
    super.dispose();
  }

  void openTab(int tab) {
    if (tab == currentTab) return;
    setState(() => currentTab = tab);
  }

  @override
  Widget build(BuildContext context) {
    final pendingCount = context.select<RegistrationReviewViewModel, int>(
        (vm) => vm.pending.length);

    return Scaffold(
      backgroundColor: AdminColors.background,
      // Keep every tab alive so switching back doesn't reload it.
      body: IndexedStack(
        index: currentTab,
        children: [
          // US #80: the needs attention panel jumps straight to a tab.
          AdminOverviewScreen(
            onOpenApprovals: () => openTab(AdminHomeScreen.approvalsTab),
            onOpenBookings: () {
              bookings.setShowRecent(false);
              openTab(AdminHomeScreen.bookingsTab);
            },
            onOpenBookingsOn: (day) {
              bookings.setShowRecent(false);
              bookings.loadDay(day);
              openTab(AdminHomeScreen.bookingsTab);
            },
            onLogout: widget.onLogout,
          ),
          AdminReviewRegistrationsScreen(
            onLogout: widget.onLogout,
            onBackToOverview: () => openTab(AdminHomeScreen.overviewTab),
          ),
          const AdminBookingsScreen(),
        ],
      ),
      bottomNavigationBar: AdminBottomNavbar(
        currentIndex: currentTab,
        onTap: openTab,
        pendingCount: pendingCount,
      ),
    );
  }
}
