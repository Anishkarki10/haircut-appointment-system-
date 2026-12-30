// Used by Admin · Bookings.
// US #87: recent bookings across every salon, newest first.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/admin_colors.dart';
import '../model/admin_booking.dart';
import '../viewmodel/admin_recent_bookings_view_model.dart';
import 'admin_booking_card.dart';
import 'shared/app_message.dart';

class AdminRecentBookingsList extends StatefulWidget {
  const AdminRecentBookingsList({super.key, this.onOpen});

  final ValueChanged<AdminBooking>? onOpen;

  @override
  State<AdminRecentBookingsList> createState() => _AdminRecentBookingsListState();
}

class _AdminRecentBookingsListState extends State<AdminRecentBookingsList> {
  final searchText = TextEditingController();

  @override
  void dispose() {
    searchText.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final vm = context.read<AdminRecentBookingsViewModel>();
      searchText.text = vm.query; // kept while the other view was open
      if (!vm.loaded) vm.load();
    });
  }

  Widget searchBox(AdminRecentBookingsViewModel vm) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: color));
    return TextField(
      controller: searchText,
      onChanged: vm.search,
      textInputAction: TextInputAction.search,
      style: const TextStyle(fontSize: 14, color: AdminColors.text),
      decoration: InputDecoration(
        hintText: 'Number, customer, phone or salon',
        hintStyle: const TextStyle(fontSize: 14, color: AdminColors.secondary),
        prefixIcon: const Icon(Icons.search, size: 20, color: AdminColors.secondary),
        suffixIcon: vm.query.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                icon: const Icon(Icons.close, size: 18, color: AdminColors.secondary),
                onPressed: () {
                  searchText.clear();
                  vm.search('');
                },
              ),
        filled: true,
        fillColor: AdminColors.surface,
        isDense: true,
        enabledBorder: border(AdminColors.border),
        focusedBorder: border(AdminColors.primary),
      ),
    );
  }

  // All, then each status in turn.
  Widget statusFilters(AdminRecentBookingsViewModel vm) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final status in [null, ...AdminRecentBookingsViewModel.statuses])
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(status == null ? 'All' : AdminBooking.labelOf(status)),
                selected: vm.status == status,
                onSelected: (_) => vm.setStatus(status),
                showCheckmark: false,
                backgroundColor: AdminColors.surface,
                selectedColor: AdminColors.primary,
                side: const BorderSide(color: AdminColors.border),
                labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: vm.status == status ? Colors.white : AdminColors.text),
              ),
            ),
        ],
      ),
    );
  }

  // A full reference that isn't in the list can still be looked up.
  Future<void> findReference(AdminRecentBookingsViewModel vm) async {
    FocusScope.of(context).unfocus();
    final booking = await vm.find();
    if (!mounted) return;
    if (booking != null) {
      widget.onOpen?.call(booking);
      return;
    }
    AppMessage.show(context,
        title: vm.error == null ? 'No booking found' : 'Couldn\'t check that reference',
        message: vm.error == null
            ? 'No booking has that reference. Capital and small letters matter.'
            : AppMessage.friendlyError(vm.error),
        type: MessageType.error);
  }

  Widget message(IconData icon, String title, String text, {Widget? action}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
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
          Text(text,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AdminColors.secondary)),
          ?action,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminRecentBookingsViewModel>();
    if (!vm.loaded && vm.error != null) {
      return Center(
        child: message(
          Icons.cloud_off_outlined,
          'Couldn\'t load recent bookings',
          AppMessage.friendlyError(vm.error),
          action: TextButton(
            onPressed: vm.load,
            child: const Text('Try again', style: TextStyle(color: AdminColors.primary)),
          ),
        ),
      );
    }
    if (!vm.loaded) {
      return const Center(child: CircularProgressIndicator(color: AdminColors.primary));
    }

    return RefreshIndicator(
      color: AdminColors.primary,
      onRefresh: vm.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          if (vm.error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(AppMessage.friendlyError(vm.error),
                  style: const TextStyle(fontSize: 13, color: AdminColors.danger)),
            ),
          if (vm.bookings.isEmpty)
            message(Icons.receipt_long_outlined, 'No bookings yet',
                'New bookings from every salon will show up here.')
          else ...[
            searchBox(vm),
            const SizedBox(height: 8),
            statusFilters(vm),
            const SizedBox(height: 8),
            if (vm.visible.isEmpty)
              message(Icons.search_off, 'No matching bookings',
                  'Nothing fits in the newest ${vm.bookings.length} bookings.',
                  action: vm.canFind && widget.onOpen != null
                      ? TextButton(
                          onPressed: vm.finding ? null : () => findReference(vm),
                          child: Text(vm.finding ? 'Looking...' : 'Find this reference',
                              style: const TextStyle(color: AdminColors.primary)),
                        )
                      : null),
            for (final booking in vm.visible)
              AdminBookingCard(
                key: ValueKey(booking.id),
                booking: booking,
                onTap: widget.onOpen == null ? null : () => widget.onOpen!(booking),
              ),
            if (vm.hasMore)
              Center(
                child: vm.loadingMore
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2, color: AdminColors.primary),
                        ),
                      )
                    : OutlinedButton(
                        onPressed: vm.loadMore,
                        style: OutlinedButton.styleFrom(foregroundColor: AdminColors.primary),
                        child: const Text('Show older bookings'),
                      ),
              ),
          ],
        ],
      ),
    );
  }
}
