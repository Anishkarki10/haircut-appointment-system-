import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/shared/app_colors.dart';
import '../../model/shared/shop_model.dart';
import '../../viewmodel/customer/customer_discover_view_model.dart';
import '../../viewmodel/shared/shop_view_model.dart';
import '../../widgets/customer/customer_discover_book_again.dart';
import '../../widgets/customer/customer_discover_header.dart';
import '../../widgets/customer/customer_discover_recent_shops.dart';
import '../../widgets/customer/customer_discover_search_bar.dart';
import '../../widgets/customer/customer_discover_shop_carousel.dart';
import '../../widgets/customer/customer_discover_widgets.dart';
import '../../widgets/customer/customer_loading_shimmer.dart';
import '../../widgets/customer/customer_location_picker.dart';
import '../../widgets/customer/customer_map_search_sheet.dart';
import '../../widgets/customer/customer_service_sheet.dart';
import '../../widgets/customer/customer_shop_filter_sheet.dart';
import 'customer_navigation_screen.dart';

// Login, Google sign-in and Splash already open this screen.
class CustomerDiscoverScreen extends StatelessWidget {
  const CustomerDiscoverScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Only the customer tabs need this ViewModel.
    return ChangeNotifierProvider(
      create: (context) => CustomerDiscoverViewModel(context.read<ShopViewModel>()),
      child: CustomerNavigationScreen(
        customerHome: (_) => const CustomerDiscoverScreen(),
        discoverBuilder: (nav) => _DiscoverPage(nav: nav),
      ),
    );
  }
}

class _DiscoverPage extends StatelessWidget {
  const _DiscoverPage({required this.nav});

  final CustomerNavigationState nav;

  Future<void> _search(BuildContext context) async {
    final vm = context.read<CustomerDiscoverViewModel>();
    final result = await openCustomerSearch(context,
        shops: vm.searchableShops, initialQuery: vm.searchController.text);
    if (!context.mounted || result == null) return;

    // Places open Maps. A shop opens its details.
    if (result.place != null) {
      vm.setSearch('');
      nav.setMapSearch(result, open: true);
    } else if (result.shop != null) {
      nav.openShopDetails(result.shop!);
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
    nav.setMapSearch(choice.pin == null ? null : MapSearchResult(query: '', place: choice.pin));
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
      key: ValueKey((section, vm.browseAll, vm.radius, vm.pin?.point,
      vm.filters, vm.searchController.text, shops.length)),
      shops: shops,
      location: vm.currentLocation,
      onOpen: nav.openShopDetails,
      onHeart: nav.toggleFavourite,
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

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CustomerDiscoverViewModel>();
    final shops = context.watch<ShopViewModel>();
    final loading = vm.discoverLoading;
    final error = vm.shopDataError;
    final ready = !loading && !error;
    final results = ready ? vm.filteredShops : <ShopModel>[];
    final ids = vm.ratingIds;
    final waiting = ids.any(vm.waitingFor);
    final cached = ids.any(vm.cachedRating);
    final failed = ids.any(vm.failedRating);

    // Keep Nearby visible until the first location check finishes.
    final all = vm.browseAll || (vm.currentLocation == null && !loading);
    final title = vm.hasSearch ? 'Search results' : (all ? 'All shops' : 'Nearby');

    return RefreshIndicator(
      key: nav.discoverRefreshKey,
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
                onFavourites: nav.openFavourites,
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
              DiscoverHeading(title, action: DiscoverIconButton(
                Icons.tune_rounded, ready ? () => _openFilters(context) : null,
                tooltip: 'Filters', count: vm.otherFilterCount,
              )),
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
                    onPressed: () => nav.setMapSearch(
                      MapSearchResult(query: vm.searchController.text.trim()), open: true,
                    ),
                    icon: const Icon(Icons.map_outlined),
                    label: const Text('Map'),
                  ),
                ]),
              if (ready && (vm.filters.activeCount > 0 || vm.hasSearch))
                Row(children: [
                  Expanded(child: Text("${results.length} ${results.length == 1 ? 'shop' : 'shops'} found")),
                  if (vm.otherFilterCount > 0)
                    TextButton(onPressed: vm.clearFilters, child: const Text('Reset all filters')),
                ]),
              const SizedBox(height: 10),
              if (loading)
                const LoadingShimmer()
              else if (error)
                TextButton(onPressed: shops.loadShops, child: const Text('Could not load shops. Retry'))
              else if (results.isNotEmpty)
                  _carousel(vm, results, 'nearby')
                else if (waiting)
                    const Center(child: CircularProgressIndicator())
                  else if (vm.filters.minimumRating != null && (failed || cached))
                      const Text('Reconnect to check all shops or clear the rating filter.')
                    else
                      _emptyShops(vm),

              // Keep searches focused on matching shops.
              if (ready && vm.showPicks) ...[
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
                  onOpen: nav.openShopDetails,
                ),
                const SizedBox(height: 12),
                CustomerServiceGuide(
                  shops: results,
                  onSelect: (id) => vm.applyServices([id]),
                  onViewAll: () => _openServices(context),
                  onMap: () => nav.changeTab(1),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}