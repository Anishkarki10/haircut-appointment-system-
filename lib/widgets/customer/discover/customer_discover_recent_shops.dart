import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import '../../../constants/shared/app_colors.dart';
import '../../../model/shared/shop_model.dart';
import '../../../utils/customer/customer_location.dart';
import '../../../widgets/shared/shop_photo.dart';

import 'customer_discover_widgets.dart';

class CustomerDiscoverRecentShops extends StatelessWidget {
  const CustomerDiscoverRecentShops({
    super.key, required this.recent, required this.currentLocation, required this.onOpen,
  });

  final List<ShopModel> recent;
  final LatLng? currentLocation;
  final ValueChanged<ShopModel> onOpen;

  @override
  Widget build(BuildContext context) {
    if (recent.isEmpty) return const SizedBox.shrink();
    return Column(children: [
      DiscoverHeading('Recently viewed', action: recent.length > 2
          ? TextButton(onPressed: () => _showAll(context), child: const Text('See all'))
          : null),
      const SizedBox(height: 6),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [for (final shop in recent) recentShopTile(shop)]),
      ),
    ]);
  }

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

  Widget recentShopTile(ShopModel shop) {
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: InkWell(
        onTap: () => onOpen(shop),
        child: SizedBox(width: 126, child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(borderRadius: BorderRadius.circular(14),
                child: SizedBox(width: 126, height: 82, child: ShopPhoto(shop: shop))),
            const SizedBox(height: 6),
            Text(shop.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            Text(shopDistanceLabel(currentLocation, shop) ?? shop.priceLabel,
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
          ],
        )),
      ),
    );
  }
}