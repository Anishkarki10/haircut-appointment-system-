// Displays the shops in list view and the message for an empty list.
import 'package:flutter/material.dart';

import '../../../constants/shared/app_colors.dart';
import '../../../model/shared/shop_model.dart';

// List mode uses the same header and preview card as map mode.
class CustomerMapList extends StatelessWidget {
  const CustomerMapList({
    super.key,
    required this.shops,
    required this.header,
    required this.buildShop,
    required this.emptyMessage,
    required this.onReturnMap,
    required this.isDemo,
  });

  final List<ShopModel> shops;
  final Widget header;
  final Widget Function(ShopModel) buildShop;
  final Widget emptyMessage;
  final VoidCallback onReturnMap;
  final bool isDemo;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      key: const PageStorageKey('customer-map-shop-list'),
      slivers: [
        SliverToBoxAdapter(child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Keep the list search bar below the system status bar too.
            Padding(
              padding: EdgeInsets.fromLTRB(
                12, MediaQuery.paddingOf(context).top + 12, 12, 12,
              ),
              child: header,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${shops.length} ${shops.length == 1 ? 'shop' : 'shops'} in this area',
                    style: const TextStyle(
                      color: AppColors.text,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    shops.isEmpty
                        ? 'Try a different map area or search.'
                        : 'Tap a pin to view that shop on the map.',
                    style: const TextStyle(color: AppColors.secondary, fontSize: 13),
                  ),
                  if (isDemo)
                    const Text('Sample shops',
                        style: TextStyle(color: AppColors.secondary, fontSize: 12)),
                ],
              ),
            ),
          ],
        )),
        // Keep the list scrollable on small screens and reuse the US13 card.
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          sliver: SliverList(delegate: SliverChildBuilderDelegate( (context, index) {
            // Use the empty-state widget instead of building a list with no shops.
            if (shops.isEmpty) {
              return Column(
                children: [
                  emptyMessage,
                  TextButton.icon(
                    onPressed: onReturnMap,
                    icon: const Icon(Icons.map_outlined),
                    label: const Text('Return to map'),
                  ),
                ],
              );
            }
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: buildShop(shops[index]),
            );
          }, childCount: shops.isEmpty ? 1 : shops.length,
          )),
        ),
      ],
    );
  }
}

// Loading, retry and empty states for the shop list.
class CustomerMapEmptyMessage extends StatelessWidget {
  const CustomerMapEmptyMessage({
    super.key,
    required this.shopsLoading,
    required this.shopsError,
    this.onRefresh,
    this.onClear,
  });

  final bool shopsLoading;
  final bool shopsError;
  final VoidCallback? onRefresh;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(shopsLoading ? 'Loading shops…' : shopsError
              ? 'Could not load shops' : 'No shops found',
              style: const TextStyle(fontWeight: FontWeight.w600)),
          if (!shopsLoading && !shopsError)
            const Text('Move the map to another area or clear the search.',
                textAlign: TextAlign.center, style: TextStyle(color: AppColors.secondary, fontSize: 12)),
          if (!shopsLoading && onRefresh != null)
            TextButton(onPressed: onRefresh, child: const Text('Refresh shops')),
          if (onClear != null)
            TextButton(onPressed: onClear, child: const Text('Clear search')),
        ],
      ),
    );
  }
}