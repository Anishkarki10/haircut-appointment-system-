// Shows the nearby shop results, filters and retry or empty states.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../constants/shared/app_colors.dart';
import '../../../model/shared/shop_model.dart';
import '../../../viewmodel/customer/customer_discover_view_model.dart';
import 'customer_loading_shimmer.dart';
import '../../../model/customer/map/customer_map_search_result.dart';
import 'customer_shop_filter_sheet.dart';

import 'customer_discover_shop_carousel.dart';
import 'customer_discover_widgets.dart';

class CustomerDiscoverNearby extends StatelessWidget {
  const CustomerDiscoverNearby({
    super.key,
    required this.shops,
    required this.onOpen,
    required this.onHeart,
    required this.onMap,
  });

  final List<ShopModel> shops;
  final ValueChanged<ShopModel> onOpen;
  final ValueChanged<ShopModel> onHeart;
  final ValueChanged<CustomerMapSearchResult?> onMap;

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
        shops: vm.shops,
        searchQuery: vm.searchController.text,
        initialFilters: vm.filters,
      ),
    );
    if (context.mounted && result != null && uid == vm.favouriteAccountId) {
      vm.setFilters(result);
    }
  }

  // Displays a message when no shops match the current filters.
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

  // Displays the nearby shops using the reusable carousel.
  Widget _shopList(CustomerDiscoverViewModel vm, List<ShopModel> results) {
    // Reuse LoadingShimmer from customer_loading_shimmer.dart.
    if (vm.discoverLoading) return const LoadingShimmer();
    if (vm.shopDataError) {
      return TextButton(
        onPressed: vm.shopModel.loadShops,
        child: const Text('Could not load shops. Retry'),
      );
    }
    if (results.isNotEmpty) {
      // Reuse CustomerDiscoverShopCarousel from customer_discover_shop_carousel.dart.
      return CustomerDiscoverShopCarousel(
        key: ValueKey('nearby-${vm.listVersion}-${results.length}'),
        shops: results,
        location: vm.currentLocation,
        onOpen: onOpen,
        onHeart: onHeart,
      );
    }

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

  // Displays location, rating or result messages above the shops.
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
                // Reuse CustomerMapSearchResult from customer_map_search_result.dart.
                CustomerMapSearchResult(query: vm.searchController.text.trim()),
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

  @override
  Widget build(BuildContext context) {
    // Watch CustomerDiscoverViewModel from customer_discover_view_model.dart so the UI updates when its data changes.
    final vm = context.watch<CustomerDiscoverViewModel>();
    final ready = !vm.discoverLoading && !vm.shopDataError;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Reuse DiscoverHeading from customer_discover_widgets.dart.
        DiscoverHeading(
          vm.sectionTitle,
          // Reuse DiscoverIconButton from customer_discover_widgets.dart.
          action: DiscoverIconButton(
            Icons.tune_rounded,
            ready ? () => _openFilters(context) : null,
            tooltip: 'Filters',
            count: vm.otherFilterCount,
          ),
        ),
        if (ready) _shopMessages(vm, shops.length),
        const SizedBox(height: 10),
        _shopList(vm, shops),
      ],
    );
  }
}