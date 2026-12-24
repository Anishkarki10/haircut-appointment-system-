import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../constants/shared/app_colors.dart';
import '../../../screens/customer/customer_notifications_screen.dart';
import '../../../viewmodel/customer/customer_discover_view_model.dart';
import '../../../viewmodel/shared/user_view_model.dart';
import '../customer_location_picker.dart';
import '../customer_map_search_sheet.dart';

import 'customer_discover_widgets.dart';

class CustomerDiscoverHeader extends StatelessWidget {
  const CustomerDiscoverHeader({
    super.key, required this.onFavourites, required this.onLocation,
  });

  final VoidCallback onFavourites;
  final ValueChanged<MapSearchResult?> onLocation;

  Future<void> _chooseLocation(BuildContext context) async {
    final vm = context.read<CustomerDiscoverViewModel>();
    FocusScope.of(context).unfocus();
    final choice = await Navigator.push<CustomerLocationChoice>(
      context,
      MaterialPageRoute<CustomerLocationChoice>(
        builder: (_) => CustomerLocationPicker(
          shops: vm.publishedShops, deviceLocation: vm.deviceLocation, pin: vm.pin,
        ),
      ),
    );
    if (!context.mounted || choice == null) return;
    vm.chooseLocation(choice.pin);
    onLocation(choice.pin == null ? null : MapSearchResult(query: '', place: choice.pin));
  }

  // Keep the notice badge tied to the signed-in customer.
  void _openNotices(BuildContext context, CustomerDiscoverViewModel vm) {
    final uid = vm.favouriteAccountId;
    final user = context.read<UserViewModel>().users;
    if (uid == null || user == null) return;
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => CustomerNotificationsScreen(
        uid: uid, reminders: user.appointmentReminders, changes: user.bookingChanges,
        readIds: {...vm.readNotices},
        onRead: (ids) {
          if (context.mounted && uid == vm.favouriteAccountId) vm.markRead(ids);
        },
      ),
    ));
  }

  Future<void> _chooseRadius(BuildContext context, CustomerDiscoverViewModel vm) async {
    final uid = vm.favouriteAccountId;
    final result = await showModalBottomSheet<double>(
      context: context, isScrollControlled: true, useSafeArea: true, showDragHandle: true,
      builder: (_) => _RadiusSheet(initial: vm.kmLabel.split(' ').first),
    );
    if (!context.mounted || uid != vm.favouriteAccountId || result == null) return;
    await vm.setRadius(result);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CustomerDiscoverViewModel>();
    final user = context.watch<UserViewModel>().users;
    final history = vm.history;
    final unread = user != null && history != null && vm.noticeReadReady &&
        customerNotices(history.appointments, reminders: user.appointmentReminders,
            changes: user.bookingChanges, now: DateTime.now())
            .any((notice) => !vm.readNotices.contains(notice.id));
    final needsLocation = vm.currentLocation == null && !vm.locating && !vm.initialLoading;
    final label = vm.pin?.name ?? (needsLocation ? 'Set location' : 'Current location');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: InkWell(
          onTap: () => _chooseLocation(context),
          child: SizedBox(height: 48, child: Row(children: [
            const Icon(Icons.location_on_rounded, color: AppColors.primary, size: 19),
            const SizedBox(width: 4),
            Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14))),
            const Icon(Icons.expand_more, size: 16),
          ])),
        )),
        TextButton(
          onPressed: () => _chooseRadius(context, vm),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            foregroundColor: AppColors.text, backgroundColor: AppColors.surface,
            side: const BorderSide(color: AppColors.border),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 86),
            child: FittedBox(fit: BoxFit.scaleDown,
                child: Text(vm.browseAll || vm.hasSearch ? 'All ▾' : '${vm.kmLabel} ▾',
                    style: const TextStyle(fontSize: 13))),
          ),
        ),
        DiscoverIconButton(Icons.favorite_border_rounded, onFavourites, tooltip: 'Favourites'),
        DiscoverIconButton(Icons.notifications_none_rounded,
            vm.noticeReadReady ? () => _openNotices(context, vm) : null,
            tooltip: 'Notifications', showBadge: unread),
      ]),
      if (vm.pin == null && vm.locationMessage != null) ...[
        Text(vm.locationMessage!, style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
        Wrap(children: [
          TextButton(onPressed: vm.locating ? null : vm.locateCustomer, child: const Text('Retry')),
          TextButton(onPressed: vm.openLocationSettings, child: const Text('Location settings')),
        ]),
      ],
    ]);
  }
}

class _RadiusSheet extends StatefulWidget {
  const _RadiusSheet({required this.initial});
  final String initial;

  @override
  State<_RadiusSheet> createState() => _RadiusSheetState();
}

class _RadiusSheetState extends State<_RadiusSheet> {
  late final _field = TextEditingController(text: widget.initial);
  String? _error;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _apply() {
    final text = _field.text.trim().replaceAll(',', '.');
    final km = double.tryParse(text);
    if (!RegExp(r'^\d*\.?\d+$').hasMatch(text) || km == null ||
        !km.isFinite || km <= 0) {
      setState(() => _error = 'Enter a positive distance in km.');
      return;
    }
    Navigator.pop(context, km);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('Search radius', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        TextField(
          controller: _field, onSubmitted: (_) => _apply(),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: 'Show shops within', suffixText: 'km',
              errorText: _error, border: const OutlineInputBorder()),
        ),
        const SizedBox(height: 12),
        Wrap(spacing: 8, children: [
          for (final km in [2, 5, 10, 20])
            ActionChip(label: Text('$km km'), onPressed: () => setState(() {
              _field.text = '$km';
              _error = null;
            })),
        ]),
        const SizedBox(height: 12),
        FilledButton(onPressed: _apply, child: const Text('Apply distance')),
        TextButton(onPressed: () => Navigator.pop(context, 0.0), child: const Text('All shops')),
      ]),
    ));
  }
}