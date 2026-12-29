// Displays the location, search distance, favourites and notification buttons.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../constants/shared/app_colors.dart';
import '../notifications/customer_notification_bell.dart';
import '../../../viewmodel/customer/customer_discover_view_model.dart';
import '../../../screens/customer/map/customer_map_location_picker_screen.dart';
import '../../../model/customer/map/customer_map_search_result.dart';

import '../../../model/shared/shop_model.dart';
import '../map/customer_map_search_sheet.dart';
import 'customer_shop_filter_sheet.dart';
import 'customer_discover_widgets.dart';
import 'customer_discover_service_sheet.dart';
import 'customer_discover_services.dart';

class CustomerDiscoverHeader extends StatelessWidget {
  const CustomerDiscoverHeader({
    super.key, required this.onFavourites, required this.onLocation,
    required this.onOpen, required this.onMap,
  });

  final VoidCallback onFavourites;
  final ValueChanged<CustomerMapSearchResult?> onLocation;

  final ValueChanged<ShopModel> onOpen;
  final ValueChanged<CustomerMapSearchResult?> onMap;

  // Opens the location picker screen and uses the returned point.
  Future<void> _chooseLocation(BuildContext context) async {
    // Get CustomerDiscoverViewModel from customer_discover_view_model.dart through Provider to call its actions.
    final vm = context.read<CustomerDiscoverViewModel>();
    // Close the keyboard before starting the next action.
    FocusScope.of(context).unfocus();
    final choice = await Navigator.push<CustomerLocationChoice>(
      context,
      MaterialPageRoute<CustomerLocationChoice>(
        // Reuse CustomerMapLocationPickerScreen from customer_map_location_picker_screen.dart.
        builder: (_) => CustomerMapLocationPickerScreen(
          shops: vm.publishedShops, deviceLocation: vm.deviceLocation, pin: vm.pin,
        ),
      ),
    );
    if (!context.mounted || choice == null) return;
    vm.chooseLocation(choice.pin);
    onLocation(choice.pin == null ? null : CustomerMapSearchResult(query: '', place: choice.pin));
  }

  // Opens the distance range sheet.
  Future<void> _chooseRadius(BuildContext context, CustomerDiscoverViewModel vm) async {
    final uid = vm.favouriteAccountId;
    final result = await showModalBottomSheet<double>(
      context: context, isScrollControlled: true, useSafeArea: true, showDragHandle: true,
      builder: (_) => _RadiusSheet(initial: vm.kmLabel.split(' ').first),
    );
    if (!context.mounted || uid != vm.favouriteAccountId || result == null) return;
    await vm.setRadius(result);
  }

  // Opens the place or shop search.
  Future<void> _search(BuildContext context) async {
    // Get CustomerDiscoverViewModel from customer_discover_view_model.dart through Provider to call its actions.
    final vm = context.read<CustomerDiscoverViewModel>();
    final result = await openCustomerSearch(context,
        shops: vm.searchableShops, initialQuery: vm.searchController.text);
    if (!context.mounted || result == null) return;

    // Places open Maps. A shop opens its details.
    if (result.place != null) {
      vm.setSearch('');
      onMap(result);
    } else if (result.shop != null) {
      onOpen(result.shop!);
    } else {
      if (result.query.isEmpty) {
        vm.showAllShops();
      }
      vm.setSearch(result.query);
    }
  }

  // Opens the reusable shop filter sheet.
  Future<void> _openFilters(BuildContext context) async {
    // Get CustomerDiscoverViewModel from customer_discover_view_model.dart through Provider to call its actions.
    final vm = context.read<CustomerDiscoverViewModel>();
    final uid = vm.favouriteAccountId;
    // Close the keyboard before starting the next action.
    FocusScope.of(context).unfocus();
    final result = await showModalBottomSheet<ShopFilters>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      // Reuse ShopFilterSheet from customer_shop_filter_sheet.dart.
      builder: (_) => ShopFilterSheet(
        shops: vm.publishedShops,
        searchQuery: vm.searchController.text,
        initialFilters: vm.filters,
      ),
    );
    if (context.mounted && result != null && uid == vm.favouriteAccountId) {
      vm.setFilters(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Watch CustomerDiscoverViewModel from customer_discover_view_model.dart so the UI updates when its data changes.
    final vm = context.watch<CustomerDiscoverViewModel>();
    final needsLocation = vm.currentLocation == null && !vm.locating && !vm.initialLoading;
    final label = vm.pin?.name ?? (needsLocation ? 'Set location' : 'Current location');

    final ready = !vm.discoverLoading && !vm.shopDataError;
    final query = vm.searchController.text.trim();

    // Keep the search, location and service controls on one green panel.
    return Material(
      color: AppColors.primary,
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(22)),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
        child: Column(children: [
          Row(children: [
            Expanded(
              child: InkWell(
                onTap: () => _chooseLocation(context),
                child: SizedBox(height: 48, child: Row(children: [
                  const Icon(Icons.location_on_rounded, color: Colors.white, size: 19),
                  const SizedBox(width: 4),
                  Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700))),
                  const Icon(Icons.expand_more, color: Colors.white, size: 16),
                ])),
              ),
            ),
            OutlinedButton(
              onPressed: () => _chooseRadius(context, vm),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white54),
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 72),
                child: FittedBox(fit: BoxFit.scaleDown,
                    child: Text(vm.browseAll || vm.hasSearch ? 'All ▾' : '${vm.kmLabel} ▾')),
              ),
            ),
            const SizedBox(width: 6),
            DiscoverIconButton(Icons.favorite_border_rounded, onFavourites, tooltip: 'Favourites'),
            const SizedBox(width: 6),
            const CustomerNotificationBell(),
          ]),
          if (vm.pin == null && vm.locationMessage != null) ...[
            Text(vm.locationMessage!, style: const TextStyle(color: Colors.white)),
            Wrap(children: [
              TextButton(
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                onPressed: vm.locating ? null : vm.locateCustomer,
                child: const Text('Retry'),
              ),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                onPressed: vm.openLocationSettings,
                child: const Text('Location settings'),
              ),
            ]),
          ],
          const SizedBox(height: 12),

          // A single tap opens the same search sheet used by Maps.
          Row(children: [
            Expanded(child: Material(
              color: Colors.white,
              shape: const StadiumBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: vm.discoverLoading ? null : () => _search(context),
                child: SizedBox(height: 48, child: Row(children: [
                  const SizedBox(width: 16),
                  const Icon(Icons.search, color: AppColors.primary, size: 21),
                  const SizedBox(width: 10),
                  Expanded(child: Text(query.isEmpty ? 'Shop or area' : query,
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: query.isEmpty ? AppColors.secondary : AppColors.text))),
                  if (query.isNotEmpty)
                    IconButton(tooltip: 'Clear search', icon: const Icon(Icons.close),
                        onPressed: () => vm.setSearch('')),
                  const SizedBox(width: 8),
                ])),
              ),
            )),
            const SizedBox(width: 10),
            Badge.count(
              count: vm.otherFilterCount,
              isLabelVisible: vm.otherFilterCount > 0,
              child: IconButton.filled(
                tooltip: 'Filters',
                style: IconButton.styleFrom(backgroundColor: Colors.white,
                    foregroundColor: AppColors.text, minimumSize: const Size.square(48)),
                onPressed: ready ? () => _openFilters(context) : null,
                icon: const Icon(Icons.tune_rounded),
              ),
            ),
          ]),
          const SizedBox(height: 6),
          // The picker and quick shortcuts update the same service filter.
          DiscoverServices(
            ids: vm.filters.serviceIds,
            onOpen: ready ? () => CustomerServiceSheet.open(context) : null,
            onChanged: vm.applyServices,
          ),
        ]),
      ),
    );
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
    // Release the controllers and listeners when this object is disposed.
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