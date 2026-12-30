// Admin bookings tab: recent bookings (US #87), or one day across every salon.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/admin_colors.dart';
import '../model/admin_booking.dart';
import '../viewmodel/admin_bookings_view_model.dart';
import '../viewmodel/admin_recent_bookings_view_model.dart';
import '../widgets/admin_booking_status.dart';
import '../widgets/admin_recent_bookings_list.dart';
import '../widgets/shared/app_message.dart';
import 'admin_booking_details_screen.dart';

class AdminBookingsScreen extends StatefulWidget {
  const AdminBookingsScreen({super.key});

  @override
  State<AdminBookingsScreen> createState() => _AdminBookingsScreenState();
}

class _AdminBookingsScreenState extends State<AdminBookingsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AdminBookingsViewModel>().loadToday();
    });
  }

  Future<void> refresh() {
    final vm = context.read<AdminBookingsViewModel>();
    if (vm.showRecent) return context.read<AdminRecentBookingsViewModel>().load();
    return vm.loadDay(vm.day);
  }

  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  String dayLabel(AdminBookingsViewModel vm) => vm.isToday
      ? 'Today'
      : '${_days[vm.day.weekday - 1]} ${vm.day.day} ${_months[vm.day.month - 1]}';

  void open(AdminBooking booking) => AdminBookingDetailsScreen.open(context, booking);

  // US #87: recent bookings, or one day at a time.
  Widget viewSwitch(AdminBookingsViewModel vm) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: SizedBox(
        width: double.infinity,
        child: SegmentedButton<bool>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: true, label: Text('Recent')),
            ButtonSegment(value: false, label: Text('By day')),
          ],
          selected: {vm.showRecent},
          onSelectionChanged: (choice) => vm.setShowRecent(choice.first),
          style: SegmentedButton.styleFrom(
            foregroundColor: AdminColors.secondary,
            selectedForegroundColor: Colors.white,
            selectedBackgroundColor: AdminColors.primary,
            side: const BorderSide(color: AdminColors.border),
          ),
        ),
      ),
    );
  }

  // Previous day, the date, next day.
  Widget dayPicker(AdminBookingsViewModel vm) {
    return Row(
      children: [
        IconButton(
          tooltip: 'Previous day',
          onPressed: vm.loading ? null : () => vm.moveDays(-1),
          icon: const Icon(Icons.chevron_left, color: AdminColors.primary),
        ),
        Expanded(
          child: Text(dayLabel(vm),
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w700, color: AdminColors.text)),
        ),
        IconButton(
          tooltip: 'Next day',
          onPressed: vm.loading ? null : () => vm.moveDays(1),
          icon: const Icon(Icons.chevron_right, color: AdminColors.primary),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminBookingsViewModel>();

    return Scaffold(
      backgroundColor: AdminColors.background,
      appBar: AppBar(
        backgroundColor: AdminColors.background,
        title: const Text('Bookings',
            style: TextStyle(fontWeight: FontWeight.w700, color: AdminColors.text)),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: vm.loading ? null : refresh,
            icon: const Icon(Icons.refresh, color: AdminColors.primary),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            viewSwitch(vm),
            Expanded(child: vm.showRecent ? AdminRecentBookingsList(onOpen: open) : body(vm)),
          ],
        ),
      ),
    );
  }

  Widget body(AdminBookingsViewModel vm) {
    if (vm.loading && !vm.loaded) {
      return const Center(
        child: CircularProgressIndicator(color: AdminColors.primary),
      );
    }
    if (!vm.loaded && vm.error != null) {
      return messageState(
        icon: Icons.cloud_off_outlined,
        title: 'Couldn\'t load bookings',
        message: AppMessage.friendlyError(vm.error),
        action: TextButton(
          onPressed: refresh,
          child: const Text('Try again', style: TextStyle(color: AdminColors.primary)),
        ),
      );
    }

    return RefreshIndicator(
      color: AdminColors.primary,
      onRefresh: refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          dayPicker(vm),
          if (vm.loading) const LinearProgressIndicator(minHeight: 2, color: AdminColors.primary),
          const SizedBox(height: 8),
          Text(
            vm.bookings.isEmpty
                ? 'No bookings on this day'
                : '${vm.bookings.length} booking${vm.bookings.length == 1 ? '' : 's'}',
            style: const TextStyle(fontSize: 13, color: AdminColors.secondary),
          ),
          const SizedBox(height: 12),
          if (vm.bookings.isEmpty)
            messageState(
              icon: Icons.event_available_outlined,
              title: 'Nothing booked yet',
              message: 'Bookings from every salon will show up here.',
            )
          else
            for (final booking in vm.bookings) AdminBookingTile(booking: booking, onTap: () => open(booking)),
        ],
      ),
    );
  }

  Widget messageState({
    required IconData icon,
    required String title,
    required String message,
    Widget? action,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 64, horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: AdminColors.secondary),
          const SizedBox(height: 12),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w700, color: AdminColors.text)),
          const SizedBox(height: 6),
          Text(message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AdminColors.secondary)),
          ?action,
        ],
      ),
    );
  }
}

// One booking: time, salon, customer, service and its status.
class AdminBookingTile extends StatelessWidget {
  const AdminBookingTile({super.key, required this.booking, this.onTap});

  final AdminBooking booking;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AdminColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AdminColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 72,
            child: Text(booking.startLabel,
                style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w700, color: AdminColors.text)),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(booking.shopName,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600, color: AdminColors.text)),
                const SizedBox(height: 3),
                Text(
                  '${booking.walkIn ? 'Walk-in' : booking.customerName} · ${booking.service}',
                  style: const TextStyle(fontSize: 12, color: AdminColors.secondary),
                ),
                const SizedBox(height: 3),
                Text('Rs. ${booking.price}',
                    style: const TextStyle(fontSize: 12, color: AdminColors.secondary)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          AdminBookingStatusChip(booking: booking),
        ],
      ),
      ),
    );
  }
}
