// Builds the scrollable Discover tab from its separate widgets.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../widgets/customer/discover/customer_loading_shimmer.dart';
import 'package:provider/provider.dart';

import '../../../constants/shared/app_colors.dart';
import '../../../model/shared/shop_model.dart';
import '../../../viewmodel/customer/customer_discover_view_model.dart';
import '../../../viewmodel/shared/shop_view_model.dart';
import '../../../model/customer/map/customer_map_search_result.dart';
import '../../../widgets/customer/discover/customer_discover_face_scan.dart';
import '../../../widgets/customer/discover/customer_discover_header.dart';
import '../../../widgets/customer/discover/customer_discover_widgets.dart';

class CustomerDiscoverTabScreen extends StatelessWidget {
  const CustomerDiscoverTabScreen({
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
  final ValueChanged<CustomerMapSearchResult?> onMap;
  final ValueChanged<CustomerMapSearchResult?> onLocation;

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

  // Wait for data before deciding that a filter has no matches.
  Widget _status(CustomerDiscoverViewModel vm) {
    if (vm.discoverLoading) return const LoadingShimmer();
    if (vm.shopDataError) {
      return TextButton(
        onPressed: vm.shopModel.loadShops,
        child: const Text('Could not load shops. Retry'),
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
        if (vm.hasSearch) const Text('Searching all areas'),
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
    // ShopViewModel publishes shop changes. Discover decides which shops to show.
    context.watch<ShopViewModel>();
    final vm = context.watch<CustomerDiscoverViewModel>();
    final ready = !vm.discoverLoading && !vm.shopDataError;
    final shops = ready ? vm.filteredShops : <ShopModel>[];
    final showPicks = ready && vm.showPicks;
    final recent = showPicks ? vm.recentShops : <ShopModel>[];

    // Keep the status bar green while the rest of Discover scrolls.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: ColoredBox(
        color: AppColors.primary,
        child: SafeArea(
          bottom: false, left: false, right: false,
          child: Material(
            color: Colors.white,
            child: RefreshIndicator(
              key: refreshKey,
              onRefresh: vm.refreshDiscover,
              color: AppColors.primary,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverToBoxAdapter(child: CustomerDiscoverHeader(
                    onFavourites: onFavourites,
                    onLocation: onLocation,
                    onOpen: onOpen,
                    onMap: onMap,
                  )),
                  if (!vm.hasSearch)
                    const SliverToBoxAdapter(child: Padding(
                      padding: EdgeInsets.fromLTRB(16, 14, 16, 0),
                      child: DiscoverFaceScan(),
                    )),

                  // Show every search or filter match. Normal browsing starts with two shops.
                  DiscoverShopSection(
                    key: ValueKey('nearby-${vm.listVersion}'),
                    title: vm.sectionTitle,
                    shops: shops,
                    preview: showPicks,
                    onOpen: onOpen,
                    onHeart: onHeart,
                    onMap: () => onMap(vm.hasSearch
                        ? CustomerMapSearchResult(query: vm.searchController.text.trim())
                        : null),
                    message: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      if (ready) _shopMessages(vm, shops.length),
                      if (shops.isEmpty) _status(vm),
                    ]),
                  ),

                  // Keep the existing top three and the customer's own viewing order.
                  if (showPicks && shops.isNotEmpty)
                    DiscoverShopSection(
                      key: ValueKey('recommended-${vm.listVersion}'),
                      title: 'Recommended',
                      shops: vm.rankShops(shops).take(3).toList(),
                      onOpen: onOpen,
                      onHeart: onHeart,
                    ),
                  if (recent.isNotEmpty)
                    DiscoverShopSection(
                      key: const ValueKey('recent'),
                      title: 'Recently viewed',
                      shops: recent,
                      recent: true,
                      onOpen: onOpen,
                      onHeart: onHeart,
                    ),

                  // Leave room for the existing floating bottom navigation.
                  SliverToBoxAdapter(child: SizedBox(
                    height: 20 + MediaQuery.paddingOf(context).bottom,
                  )),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}