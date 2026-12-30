import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/admin_colors.dart';
import '../viewmodel/admin_conflicts_view_model.dart';
import '../viewmodel/admin_dashboard_view_model.dart';
import '../viewmodel/admin_reports_view_model.dart';
import '../viewmodel/registration_review_view_model.dart';
import '../widgets/shared/app_message.dart';
import '../widgets/admin_attention_tile.dart';
import '../widgets/admin_bookings_chart.dart';
import '../widgets/admin_header.dart';
import 'admin_conflicts_screen.dart';
import 'admin_no_shows_screen.dart';
import 'admin_reports_screen.dart';
import '../widgets/admin_stat_card.dart';

class AdminOverviewScreen extends StatefulWidget {
  const AdminOverviewScreen({
    super.key,
    this.onOpenApprovals,
    this.onOpenBookings,
    this.onOpenBookingsOn,
    this.onLogout,
  });

  final VoidCallback? onLogout;

  // Switch the admin home to another tab.
  final VoidCallback? onOpenApprovals;
  final VoidCallback? onOpenBookings;
  final ValueChanged<DateTime>? onOpenBookingsOn;

  @override
  State<AdminOverviewScreen> createState() => _AdminOverviewScreenState();
}

class _AdminOverviewScreenState extends State<AdminOverviewScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AdminDashboardViewModel>().load();
      context.read<AdminConflictsViewModel>().load();
      context.read<AdminReportsViewModel>().load();
    });
  }

  // Reload the figures and the pending list behind the approvals badge.
  Future<void> refresh() async {
    final reviews = context.read<RegistrationReviewViewModel>();
    final conflicts = context.read<AdminConflictsViewModel>();
    final reports = context.read<AdminReportsViewModel>();
    await Future.wait([
      context.read<AdminDashboardViewModel>().load(),
      reviews.loadPending(),
      conflicts.load(),
      reports.load(),
    ]);
  }

  // Shown instead of the figures when the first load fails.
  Widget buildError(AdminDashboardViewModel vm) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AdminColors.dangerBackground,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Icon(Icons.cloud_off_outlined, color: AdminColors.danger),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Couldn\'t load the figures. ${AppMessage.friendlyError(vm.error)}',
              style: TextStyle(fontSize: 13, color: AdminColors.text),
            ),
          ),
          TextButton(
            onPressed: vm.loading ? null : refresh,
            child: Text(
              'Retry',
              style: TextStyle(color: AdminColors.danger),
            ),
          ),
        ],
      ),
    );
  }

  // Pending tasks and alerts, or an all clear message when there are none.
  // US #81: the week's total and its busiest day under the chart.
  Widget buildWeekSummary(AdminDashboardViewModel vm) {
    if (vm.week.isEmpty) return const SizedBox.shrink();
    final total = vm.week.fold<int>(0, (sum, d) => sum + d.count);
    final busiest = vm.week.reduce((a, b) => b.count > a.count ? b : a);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Text(
        total == 0
            ? 'No bookings in the last 7 days'
            : '${formatCount(total)} booking${total == 1 ? '' : 's'} in the last 7 days'
                ' · busiest on ${busiest.weekdayName}',
        style: TextStyle(fontSize: 12, color: AdminColors.secondary),
      ),
    );
  }

  // US #86: say so when nothing clashes, and keep the check one tap away.
  Widget buildConflictCheck(int conflicts) {
    final checked = context.select<AdminConflictsViewModel, bool>((c) => c.loaded);
    if (!checked || conflicts > 0) return const SizedBox.shrink();
    return InkWell(
      onTap: openConflicts,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Icon(Icons.event_available_outlined, size: 18, color: AdminColors.green),
            SizedBox(width: 10),
            Expanded(
              child: Text('No booking conflicts in the next 30 days',
                  style: TextStyle(fontSize: 13, color: AdminColors.text)),
            ),
            Icon(Icons.chevron_right, size: 20, color: AdminColors.secondary),
          ],
        ),
      ),
    );
  }

  // US106: the way in to sorted reports, or to try again, when none are open.
  Widget buildReportsLink(int reports) {
    final failed = context.select<AdminReportsViewModel, bool>((r) => !r.loaded && r.error != null);
    final loaded = context.select<AdminReportsViewModel, bool>((r) => r.loaded);
    if (reports > 0 || (!loaded && !failed)) return const SizedBox.shrink();
    return InkWell(
      onTap: () => AdminReportsScreen.open(context),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Icon(failed ? Icons.cloud_off_outlined : Icons.support_agent_outlined,
                size: 18, color: failed ? AdminColors.danger : AdminColors.green),
            const SizedBox(width: 10),
            Expanded(
              child: Text(failed ? 'Couldn\'t check problem reports' : 'No open problem reports',
                  style: TextStyle(fontSize: 13, color: AdminColors.text)),
            ),
            Icon(Icons.chevron_right, size: 20, color: AdminColors.secondary),
          ],
        ),
      ),
    );
  }

  void openConflicts() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AdminConflictsScreen()),
    );
  }

  Widget buildAttention(AdminDashboardViewModel vm, int pending, int conflicts, int reports) {
    final attention = vm.attention;
    String plural(int n, String word) => '$n $word${n == 1 ? '' : 's'}';
    final tiles = [
      // US #44: clashing bookings first, they affect customers soonest.
      if (conflicts > 0)
        AdminAttentionTile(
          icon: Icons.layers_outlined,
          title: '${plural(conflicts, 'booking conflict')} to resolve',
          subtitle: 'Overlapping or outside salon hours',
          iconColor: AdminColors.danger,
          backgroundColor: AdminColors.dangerBackground,
          onTap: openConflicts,
        ),
      if (pending > 0)
        AdminAttentionTile(
          icon: Icons.how_to_reg_outlined,
          title: '${plural(pending, 'salon')} waiting for approval',
          subtitle: 'Review new registrations',
          iconColor: AdminColors.warning,
          backgroundColor: AdminColors.warningBackground,
          onTap: widget.onOpenApprovals,
        ),
      // US106: customers waiting for an answer.
      if (reports > 0)
        AdminAttentionTile(
          icon: Icons.support_agent_outlined,
          title: '${plural(reports, 'problem report')} to sort out',
          subtitle: 'Reported by customers',
          iconColor: AdminColors.warning,
          backgroundColor: AdminColors.warningBackground,
          onTap: () => AdminReportsScreen.open(context),
        ),
      if (attention.cancelledToday > 0)
        AdminAttentionTile(
          icon: Icons.event_busy_outlined,
          title: '${plural(attention.cancelledToday, 'booking')} cancelled or missed today',
          subtitle: 'See today\'s bookings',
          iconColor: AdminColors.danger,
          backgroundColor: AdminColors.dangerBackground,
          onTap: widget.onOpenBookings,
        ),
      // US38: customers who missed bookings this month.
      if (vm.noShowCount > 0)
        AdminAttentionTile(
          icon: Icons.person_off_outlined,
          title: '${plural(vm.noShowCount, 'no-show')} in the last 30 days',
          subtitle: vm.repeatNoShows > 0
              ? '${plural(vm.repeatNoShows, 'customer')} missed more than once'
              : 'See who missed their booking',
          iconColor: AdminColors.danger,
          backgroundColor: AdminColors.dangerBackground,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const AdminNoShowsScreen()),
          ),
        ),
      if (attention.pausedShops > 0)
        AdminAttentionTile(
          icon: Icons.pause_circle_outline,
          title: '${plural(attention.pausedShops, 'salon')} paused new bookings',
          subtitle: 'Customers can\'t book these salons right now',
          iconColor: AdminColors.primary,
          backgroundColor: AdminColors.chartBackground,
        ),
    ];

    if (tiles.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AdminColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AdminColors.border),
        ),
        child: Row(
          children: [
            Icon(Icons.check_circle_outline, color: AdminColors.green),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'All clear, nothing needs your attention.',
                style: TextStyle(fontSize: 13, color: AdminColors.text),
              ),
            ),
          ],
        ),
      );
    }
    return Column(children: tiles);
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
      style: TextStyle(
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

    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return '${days[now.weekday - 1]} '
        '${now.day} ${months[now.month - 1]}';
  }

  // Temporary action until navigation is connected.
  void showComingSoon(BuildContext context, String feature) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$feature coming soon')));
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminDashboardViewModel>();
    final conflicts = context.select<AdminConflictsViewModel, int>(
      (c) => c.conflicts.length,
    );
    final reports = context.select<AdminReportsViewModel, int>((r) => r.openCount);
    final pending = context.select<RegistrationReviewViewModel, int>(
      (reviews) => reviews.pending.length,
    );

    return Scaffold(
      backgroundColor: AdminColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AdminHeader(
              onRoleTap: (role) {
                showComingSoon(context, role);
              },
              onLogout: widget.onLogout,
            ),

            Expanded(
              child: RefreshIndicator(
                color: AdminColors.primary,
                onRefresh: refresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(18),
                  children: [
                    const SizedBox(height: 8),

                    Text(
                      'ADMIN CONSOLE',
                      style: TextStyle(
                        color: AdminColors.primary,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.5,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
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
                      style: TextStyle(
                        fontSize: 14,
                        color: AdminColors.secondary,
                      ),
                    ),

                    const SizedBox(height: 24),

                    if (!vm.loaded && vm.error != null) ...[
                      buildError(vm),
                      const SizedBox(height: 16),
                    ],

                    buildStats(vm),

                    const SizedBox(height: 24),

                    sectionTitle('Needs attention'),

                    const SizedBox(height: 6),

                    buildAttention(vm, pending, conflicts, reports),

                    buildConflictCheck(conflicts),

                    buildReportsLink(reports),

                    const SizedBox(height: 24),

                    sectionTitle('Bookings this week'),

                    const SizedBox(height: 10),

                    AdminBookingsChart(
                      days: vm.week,
                      onDayTap: widget.onOpenBookingsOn == null
                          ? null
                          : (day) => widget.onOpenBookingsOn!(day.date),
                    ),

                    buildWeekSummary(vm),

                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
