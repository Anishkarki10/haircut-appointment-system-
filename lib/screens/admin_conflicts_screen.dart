// Admin screen for US #44 and US #85: bookings in the next 30 days that
// overlap or no longer fit the salon's schedule, and a way to resolve each.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/admin_colors.dart';
import '../model/admin_booking.dart';
import '../model/booking_conflict.dart';
import '../viewmodel/admin_conflicts_view_model.dart';
import '../widgets/admin_cancel_booking_sheet.dart';
import '../widgets/admin_conflict_card.dart';
import '../widgets/shared/app_message.dart';
import 'admin_booking_details_screen.dart';

class AdminConflictsScreen extends StatefulWidget {
  const AdminConflictsScreen({super.key});

  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  // '2026-12-24' -> 'Thu 24 Dec'
  static String dayLabel(String date) {
    final d = DateTime.tryParse(date);
    return d == null ? date : '${_days[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}';
  }

  @override
  State<AdminConflictsScreen> createState() => _AdminConflictsScreenState();
}

class _AdminConflictsScreenState extends State<AdminConflictsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final vm = context.read<AdminConflictsViewModel>();
      if (mounted && !vm.loaded) vm.load();
    });
  }

  Future<void> refresh() => context.read<AdminConflictsViewModel>().load();

  // US #85: ask why, then cancel the booking to resolve the conflict.
  Future<void> cancel(BookingConflict conflict, AdminBooking booking) async {
    final vm = context.read<AdminConflictsViewModel>();
    final reason = await AdminCancelBookingSheet.show(context, booking: booking);
    if (reason == null || !mounted) return;
    final success = await vm.resolve(conflict, booking, reason);
    if (!mounted) return;
    AppMessage.show(context,
      title: success ? 'Booking cancelled' : 'Unable to cancel',
      message: success
          ? '${booking.customerName} and ${booking.shopName} will see your reason.'
          : AppMessage.friendlyError(vm.error),
      type: success ? MessageType.success : MessageType.error,
    );
  }

  // 9:05 AM, for "Last checked at".
  String checkedLabel(DateTime time) =>
      AdminBooking.timeLabel(time.hour * 60 + time.minute);

  // US #86: nothing overlaps and every booking fits its salon's schedule.
  Widget noConflicts(AdminConflictsViewModel vm) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: AdminColors.chartBackground,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.event_available_outlined, size: 36, color: AdminColors.green),
          ),
          const SizedBox(height: 16),
          const Text('No booking conflicts',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AdminColors.text)),
          const SizedBox(height: 6),
          Text(
            'No bookings overlap, and every booking in the next '
            '${AdminConflictsViewModel.days} days fits its salon\'s hours.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: AdminColors.secondary),
          ),
          if (vm.checkedAt != null) ...[
            const SizedBox(height: 10),
            Text('Last checked at ${checkedLabel(vm.checkedAt!)}',
                style: const TextStyle(fontSize: 12, color: AdminColors.secondary)),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminConflictsViewModel>();

    return Scaffold(
      backgroundColor: AdminColors.background,
      appBar: AppBar(
        backgroundColor: AdminColors.background,
        title: const Text('Booking conflicts',
            style: TextStyle(fontWeight: FontWeight.w700, color: AdminColors.text)),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: vm.loading ? null : refresh,
            icon: const Icon(Icons.refresh, color: AdminColors.primary),
          ),
        ],
      ),
      body: SafeArea(child: body(vm)),
    );
  }

  Widget body(AdminConflictsViewModel vm) {
    if (vm.loading && !vm.loaded) {
      return const Center(
        child: CircularProgressIndicator(color: AdminColors.primary),
      );
    }
    if (!vm.loaded && vm.error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_outlined, size: 48, color: AdminColors.secondary),
              const SizedBox(height: 12),
              const Text('Couldn\'t check for conflicts',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AdminColors.text)),
              const SizedBox(height: 6),
              Text(AppMessage.friendlyError(vm.error),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, color: AdminColors.secondary)),
              TextButton(
                onPressed: refresh,
                child: const Text('Try again', style: TextStyle(color: AdminColors.primary)),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: AdminColors.primary,
      onRefresh: refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          if (vm.conflicts.isNotEmpty)
            Text(
              '${vm.conflicts.length} conflict${vm.conflicts.length == 1 ? '' : 's'} '
              'in the next ${AdminConflictsViewModel.days} days',
              style: const TextStyle(fontSize: 13, color: AdminColors.secondary),
            ),
          const SizedBox(height: 4),
          if (vm.conflicts.isEmpty) noConflicts(vm),
          for (var i = 0; i < vm.conflicts.length; i++) ...[
            if (i == 0 || vm.conflicts[i].date != vm.conflicts[i - 1].date)
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 8),
                child: Text(AdminConflictsScreen.dayLabel(vm.conflicts[i].date).toUpperCase(),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                      color: AdminColors.primary,
                    )),
              ),
            AdminConflictCard(
              conflict: vm.conflicts[i],
              isBusy: vm.isBusy,
              onOpen: (booking) => AdminBookingDetailsScreen.open(context, booking),
              onCancel: (booking) => cancel(vm.conflicts[i], booking),
            ),
          ],
        ],
      ),
    );
  }
}
