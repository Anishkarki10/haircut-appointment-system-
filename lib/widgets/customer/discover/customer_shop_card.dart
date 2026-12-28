// A compact shop card shared by Discover and Favourites.
// Displays a compact shop card with the shop information and available actions.
import 'package:flutter/material.dart';
import '../../../constants/shared/app_colors.dart';
import '../../shared/shop_photo.dart';
import '../../../model/shared/shop_model.dart';
import '../../shared/review_widgets.dart';

class ShopCard extends StatelessWidget {
  const ShopCard({
    super.key,
    required this.shop,
    required this.onTap,
    required this.onFavouriteTap,
    this.distanceLabel,
  });

  final ShopModel shop;
  final VoidCallback onTap;
  final VoidCallback onFavouriteTap;
  final String? distanceLabel;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Always use the actual uploaded shop image.
                ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: SizedBox(
                    width: 94,
                    height: 126,
                    // Reuse ShopPhoto from shop_photo.dart.
                    child: ShopPhoto(shop: shop),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: shopInformation()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Displays the shop name, address, price, rating and booking status.
  Widget shopInformation() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(shop.name, maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.text,
                      fontSize: 16, fontWeight: FontWeight.w700,
                      letterSpacing: -0.35)),
            ),
            IconButton(
              tooltip: shop.isFavourite ? 'Remove favourite' : 'Add favourite',
              onPressed: onFavouriteTap,
              icon: Icon(shop.isFavourite ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
                  color: shop.isFavourite ? AppColors.danger : AppColors.primary,
                  size: 21),
              style: IconButton.styleFrom(backgroundColor: AppColors.selected),
            ),
          ],
        ),
        Text(shop.address.trim().isEmpty ? 'Address not listed' : shop.address,
            maxLines: 2, overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.secondary, fontSize: 12)),
        const SizedBox(height: 5),
        // Reuse ShopRatingRow from review_widgets.dart.
        ShopRatingRow(barberId: shop.placeId, fontSize: 11),
        if (distanceLabel != null) ...[
          const SizedBox(height: 4),
          Text('$distanceLabel · straight line', style: const TextStyle(
              color: AppColors.primary, fontSize: 11)),
        ],
        const SizedBox(height: 8),
        Wrap(
          spacing: 6, runSpacing: 5,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              decoration: BoxDecoration(color: AppColors.selected,
                  borderRadius: BorderRadius.circular(10)),
              child: Text(shop.priceLabel, style: const TextStyle(
                  color: AppColors.primary, fontWeight: FontWeight.w600, fontSize: 12)),
            ),
            if (shop.crowdLevel != null)
              Text(shop.crowdLevel!, style: const TextStyle(fontSize: 11, color: AppColors.secondary)),
            if (shop.nextSlot != null && shop.nextSlot!.isNotEmpty)
              Text(shop.nextSlot!, style: const TextStyle(fontSize: 11, color: AppColors.secondary)),
          ],
        ),
      ],
    );
  }
}