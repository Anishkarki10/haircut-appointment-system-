// Displays the recommended shops using the Discover carousel.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../model/shared/shop_model.dart';
import '../../../viewmodel/customer/customer_discover_view_model.dart';

import 'customer_discover_shop_carousel.dart';
import 'customer_discover_widgets.dart';

class CustomerDiscoverRecommended extends StatelessWidget {
  const CustomerDiscoverRecommended({
    super.key,
    required this.shops,
    required this.onOpen,
    required this.onHeart,
  });

  final List<ShopModel> shops;
  final ValueChanged<ShopModel> onOpen;
  final ValueChanged<ShopModel> onHeart;

  @override
  Widget build(BuildContext context) {
    if (shops.isEmpty) return const SizedBox.shrink();

    // Watch CustomerDiscoverViewModel from customer_discover_view_model.dart so the UI updates when its data changes.
    final vm = context.watch<CustomerDiscoverViewModel>();
    // Rank the same shops shown in Nearby.
    final picks = vm.rankShops(shops).take(3).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 6),
        // Reuse DiscoverHeading from customer_discover_widgets.dart.
        const DiscoverHeading('Recommended', icon: Icons.auto_awesome_rounded),
        const SizedBox(height: 12),
        // Reuse CustomerDiscoverShopCarousel from customer_discover_shop_carousel.dart.
        CustomerDiscoverShopCarousel(
          key: ValueKey('recommended-${vm.listVersion}-${picks.length}'),
          shops: picks,
          location: vm.currentLocation,
          onOpen: onOpen,
          onHeart: onHeart,
        ),
      ],
    );
  }
}