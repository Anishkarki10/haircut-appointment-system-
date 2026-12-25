import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../constants/customer/discover/customer_discover_style.dart';
import '../../../constants/shared/app_colors.dart';
import '../../../model/shared/shop_model.dart';
import '../../../viewmodel/customer/customer_discover_view_model.dart';
import '../../../viewmodel/shared/shop_view_model.dart';
import '../../../model/customer/map/customer_map_search_result.dart';
import '../../../widgets/customer/discover/customer_discover_book_again.dart';
import '../../../widgets/customer/discover/customer_discover_explore_by_price.dart';
import '../../../widgets/customer/discover/customer_discover_face_scan.dart';
import '../../../widgets/customer/discover/customer_discover_header.dart';
import '../../../widgets/customer/discover/customer_discover_map_button.dart';
import '../../../widgets/customer/discover/customer_discover_nearby.dart';
import '../../../widgets/customer/discover/customer_discover_recent_shops.dart';
import '../../../widgets/customer/discover/customer_discover_recommended.dart';
import '../../../widgets/customer/discover/customer_discover_search_bar.dart';
import '../../../widgets/customer/discover/customer_discover_service_sheet.dart';
import '../../../widgets/customer/discover/customer_discover_services.dart';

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

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CustomerDiscoverViewModel>();
    context.watch<ShopViewModel>();
    final ready = !vm.discoverLoading && !vm.shopDataError;

    // Filter once for Nearby, Recommended and Explore by price.
    final shops = ready ? vm.filteredShops : <ShopModel>[];
    void openServices() => CustomerServiceSheet.open(context);

    return RefreshIndicator(
      key: refreshKey,
      color: AppColors.primary,
      onRefresh: vm.refreshDiscover,
      child: DecoratedBox(
        decoration: const BoxDecoration(color: CustomerDiscoverStyle.background),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            18, 12, 18, 20 + MediaQuery.paddingOf(context).bottom,
          ),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CustomerDiscoverHeader(
                onFavourites: onFavourites,
                onLocation: onLocation,
              ),
              const SizedBox(height: 10),
              CustomerDiscoverSearchBar(onOpen: onOpen, onMap: onMap),
              const SizedBox(height: 12),
              DiscoverServices(
                ids: vm.filters.serviceIds,
                onOpen: ready ? openServices : null,
                onChanged: vm.applyServices,
              ),
              if (!vm.hasSearch) ...[
                const SizedBox(height: 14),
                const DiscoverFaceScan(),
              ],
              const SizedBox(height: 12),
              CustomerDiscoverNearby(
                shops: shops,
                onOpen: onOpen,
                onHeart: onHeart,
                onMap: onMap,
              ),

              // Keep search results separate from suggestions.
              if (ready && vm.showPicks) ...[
                CustomerDiscoverRecommended(
                  shops: shops,
                  onOpen: onOpen,
                  onHeart: onHeart,
                ),
                // These two sections hide when there is no history.
                CustomerDiscoverBookAgain(
                  history: vm.history,
                  shops: vm.publishedShops,
                ),
                CustomerDiscoverRecentShops(
                  recent: vm.recentShops,
                  currentLocation: vm.currentLocation,
                  onOpen: onOpen,
                ),
                const SizedBox(height: 12),
                CustomerDiscoverExploreByPrice(
                  shops: shops,
                  onSelect: (id) => vm.applyServices([id]),
                  onViewAll: openServices,
                ),
                CustomerDiscoverMapButton(onTap: () => onMap(null)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}