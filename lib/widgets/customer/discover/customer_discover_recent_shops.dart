// Shows recently viewed shops and opens the full recent list.
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import '../../../constants/shared/app_colors.dart';
import '../../../model/shared/shop_model.dart';
import '../../../utils/customer/customer_location.dart';
import '../../../widgets/shared/shop_photo.dart';

import 'customer_discover_widgets.dart';

class CustomerDiscoverRecentShops extends StatelessWidget {
  const CustomerDiscoverRecentShops({
    super.key,
    required this.recent,
    required this.currentLocation,
    required this.onOpen,
  });

  final List<ShopModel> recent;
  final LatLng? currentLocation;
  final ValueChanged<ShopModel> onOpen;

  @override
  Widget build(BuildContext context) {
    if (recent.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Reuse DiscoverHeading from customer_discover_widgets.dart.
          DiscoverHeading(
            'Recently viewed',
            action: recent.length > 2
                ? TextButton(
              onPressed: () => _showAll(context),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
              ),
              child: const Text('See all'),
            )
                : null,
          ),
          const SizedBox(height: 10),
          // Fit two cards across the screen with the same spacing.
          LayoutBuilder(
            builder: (context, constraints) {
              final width = ((constraints.maxWidth - 10) / 2)
                  .clamp(120.0, 180.0).toDouble();

              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < recent.length; i++) ...[
                      if (i > 0) const SizedBox(width: 10),
                      recentShopTile(recent[i], width),
                    ],
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // Use the same size, photo and text layout for every recent shop.
  Widget recentShopTile(ShopModel shop, double width) {
    final distance = shopDistanceLabel(currentLocation, shop);
    final location = distance ??
        (shop.address.isEmpty ? 'Address not listed' : shop.address);

    return SizedBox(
      width: width,
      child: Material(
        color: AppColors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          onTap: () => onOpen(shop),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Reuse ShopPhoto from shop_photo.dart.
              SizedBox(height: 90, child: ShopPhoto(shop: shop)),
              Padding(
                padding: const EdgeInsets.all(11),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      shop.name.isEmpty ? 'Barbershop' : shop.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 14,
                          color: AppColors.secondary,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            location,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.secondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      shop.priceLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Opens the full list of recently viewed shops.
  Future<void> _showAll(BuildContext context) async {
    final shop = await showModalBottomSheet<ShopModel>(
      context: context, useSafeArea: true, showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (sheet) => SafeArea(child: ListView(
        shrinkWrap: true,
        children: [
          const Padding(padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text('Recently viewed', style: TextStyle(
                  fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.text))),
          for (final item in recent)
            ListTile(
              leading: ClipRRect(borderRadius: BorderRadius.circular(12),
                  child: SizedBox.square(dimension: 42, child: ShopPhoto(shop: item))),
              title: Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(item.priceLabel),
              trailing: const Icon(Icons.chevron_right, color: AppColors.primary),
              onTap: () => Navigator.pop(sheet, item),
            ),
        ],
      )),
    );
    if (context.mounted && shop != null) onOpen(shop);
  }
}