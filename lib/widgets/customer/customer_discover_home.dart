import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/shared/app_colors.dart';
import '../../model/shared/shop_model.dart';
import '../../viewmodel/customer/customer_discover_view_model.dart';
import '../../viewmodel/shared/shop_view_model.dart';
import 'customer_discover_book_again.dart';
import 'customer_discover_header.dart';
import 'customer_discover_recent_shops.dart';
import 'customer_discover_search_bar.dart';
import 'customer_discover_shop_carousel.dart';
import 'customer_discover_widgets.dart';
import 'customer_loading_shimmer.dart';
import 'customer_location_picker.dart';
import 'customer_map_search_sheet.dart';
import 'customer_service_sheet.dart';
import 'customer_shop_filter_sheet.dart';

class CustomerDiscoverHome extends StatelessWidget {
  const CustomerDiscoverHome({
    super.key,
    required this.refreshKey,
    required this.onFavourites,
    required this.onOpen,
    required this.onHeart,
    required this.onMap,
    required this.onLocation,
  });

  final GlobalKey<RefreshIndicatorState> refreshKey;
  final VoidCallback onFavourites;
  final ValueChanged<ShopModel> onOpen;
  final ValueChanged<ShopModel> onHeart;
  final ValueChanged<MapSearchResult?> onMap;
  final ValueChanged<MapSearchResult?> onLocation;

  Future<void> _search(BuildContext context) async {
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
      if (result.query.isEmpty) vm.showAllShops();
      vm.setSearch(result.query);
    }
  }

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

  // All services and View all open the same picker.
  Future<void> _openServices(BuildContext context) async {
    final vm = context.read<CustomerDiscoverViewModel>();
    FocusScope.of(context).unfocus();
    final ids = await CustomerServiceSheet.show(
      context,
      shops: vm.shops.where((shop) => shop.acceptingClients).toList(),
      initialIds: vm.filters.serviceIds,
    );
    if (context.mounted && ids != null) vm.applyServices(ids);
  }

  Future<void> _openFilters(BuildContext context) async {
    final vm = context.read<CustomerDiscoverViewModel>();
    FocusScope.of(context).unfocus();
    final result = await showModalBottomSheet<ShopFilters>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ShopFilterSheet(
        shops: vm.shops,
        searchQuery: vm.searchController.text,
        initialFilters: vm.filters,
      ),
    );
    if (context.mounted && result != null) vm.setFilters(result);
  }

  // Nearby and Recommended use the same card and favourite action.
  Widget _carousel(CustomerDiscoverViewModel vm, List<ShopModel> shops, String section) {
    return CustomerDiscoverShopCarousel(
      key: ValueKey('$section-${vm.listVersion}-${shops.length}'),
      shops: shops,
      location: vm.currentLocation,
      onOpen: onOpen,
      onHeart: onHeart,
    );
  }

  Widget _emptyShops(CustomerDiscoverViewModel vm) {
    final noShops = vm.publishedShops.isEmpty;
    final outsideRadius = !noShops && vm.shops.isEmpty &&
        vm.currentLocation != null && !vm.browseAll;
    String message = 'Try a different search or change your filters.';
    if (noShops) {
      message = 'No barber shops have published a location yet.';
    } else if (outsideRadius) {
      message = 'No published shops within ${vm.kmLabel} of you.';
    }
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Center(child: Column(children: [
        const CircleAvatar(backgroundColor: AppColors.selected,
            child: Icon(Icons.search_off, color: AppColors.primary)),
        const SizedBox(height: 12),
        const Text('No shops found', style: TextStyle(fontWeight: FontWeight.w700)),
        Text(message, textAlign: TextAlign.center),
        if (outsideRadius)
          TextButton(onPressed: vm.showAllShops, child: const Text('Show all shops')),
        TextButton(onPressed: vm.shopModel.loadShops, child: const Text('Refresh shops')),
        if (vm.filters.activeCount > 0 || vm.hasSearch)
          TextButton(onPressed: vm.resetSearch, child: const Text('Clear search and filters')),
      ])),
    );
  }

  Widget _shopList(CustomerDiscoverViewModel vm, List<ShopModel> results) {
    if (vm.discoverLoading) return const LoadingShimmer();
    if (vm.shopDataError) {
      return TextButton(
        onPressed: vm.shopModel.loadShops,
        child: const Text('Could not load shops. Retry'),
      );
    }
    if (results.isNotEmpty) return _carousel(vm, results, 'nearby');

    final ids = vm.ratingIds;
    if (ids.any(vm.waitingFor)) {
      return const Center(child: CircularProgressIndicator());
    }
    if (vm.filters.minimumRating != null &&
        (ids.any(vm.failedRating) || ids.any(vm.cachedRating))) {
      return const Text('Reconnect to check all shops or clear the rating filter.');
    }
    return _emptyShops(vm);
  }

  Widget _shopMessages(CustomerDiscoverViewModel vm, int count) {
    final shops = vm.shopModel;
    final ids = vm.ratingIds;
    final waiting = ids.any(vm.waitingFor);
    final cached = ids.any(vm.cachedRating);
    final failed = ids.any(vm.failedRating);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (shops.loaded && !shops.loading && shops.error != null)
          TextButton(onPressed: vm.refreshDiscover,
              child: const Text('Showing saved shops. Tap to retry.')),
        if (waiting && vm.filters.needsRatings) const Text('Checking ratings…'),
        if (cached) const Text('Showing saved ratings. Results may be incomplete offline.'),
        if (failed || cached)
          TextButton(onPressed: vm.retryRatings,
              child: Text(failed ? 'Some ratings unavailable. Retry' : 'Refresh ratings')),
        if (vm.hasSearch)
          Row(children: [
            const Expanded(child: Text('Searching all areas')),
            TextButton.icon(
              onPressed: () => onMap(
                MapSearchResult(query: vm.searchController.text.trim()),
              ),
              icon: const Icon(Icons.map_outlined),
              label: const Text('Map'),
            ),
          ]),
        if (vm.filters.activeCount > 0 || vm.hasSearch)
          Row(children: [
            Expanded(child: Text("$count ${count == 1 ? 'shop' : 'shops'} found")),
            if (vm.otherFilterCount > 0)
              TextButton(onPressed: vm.clearFilters, child: const Text('Reset all filters')),
          ]),
      ],
    );
  }

  // Hide these sections while the customer is searching.
  Widget _suggestions(BuildContext context, CustomerDiscoverViewModel vm,
      List<ShopModel> results) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (results.isNotEmpty) ...[
          const SizedBox(height: 6),
          const DiscoverHeading('Recommended', icon: Icons.auto_awesome_rounded),
          const SizedBox(height: 12),
          _carousel(vm, vm.rankShops(results).take(3).toList(), 'recommended'),
        ],
        CustomerDiscoverBookAgain(history: vm.history, shops: vm.publishedShops),
        CustomerDiscoverRecentShops(
          recent: vm.recentShops,
          currentLocation: vm.currentLocation,
          onOpen: onOpen,
        ),
        const SizedBox(height: 12),
        CustomerServiceGuide(
          shops: results,
          onSelect: (id) => vm.applyServices([id]),
          onViewAll: () => _openServices(context),
          onMap: () => onMap(null),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CustomerDiscoverViewModel>();
    context.watch<ShopViewModel>();
    final loading = vm.discoverLoading;
    final error = vm.shopDataError;
    final ready = !loading && !error;
    final results = ready ? vm.filteredShops : <ShopModel>[];
    return RefreshIndicator(
      key: refreshKey,
      color: AppColors.primary,
      onRefresh: vm.refreshDiscover,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [AppColors.selected, AppColors.background, AppColors.background],
            stops: [0, 0.48, 1],
          ),
        ),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(18, 12, 18, 20 + MediaQuery.paddingOf(context).bottom),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CustomerDiscoverHeader(
                onFavourites: onFavourites,
                onLocation: () => _chooseLocation(context),
              ),
              const SizedBox(height: 10),
              CustomerDiscoverSearchBar(
                controller: vm.searchController,
                onSearch: loading ? null : () => _search(context),
                onClear: () => vm.setSearch(''),
              ),
              const SizedBox(height: 12),
              DiscoverServices(
                ids: vm.filters.serviceIds,
                onOpen: ready ? () => _openServices(context) : null,
                onChanged: vm.applyServices,
              ),
              if (!vm.hasSearch) ...[
                const SizedBox(height: 14),
                const DiscoverFaceScan(),
              ],
              const SizedBox(height: 12),
              DiscoverHeading(vm.sectionTitle, action: DiscoverIconButton(
                Icons.tune_rounded, ready ? () => _openFilters(context) : null,
                tooltip: 'Filters', count: vm.otherFilterCount,
              )),
              if (ready) _shopMessages(vm, results.length),
              const SizedBox(height: 10),
              _shopList(vm, results),
              if (ready && vm.showPicks) _suggestions(context, vm, results),
            ],
          ),
        ),
      ),
    );
  }
}