// A compact shop card shared by Discover and Favourites.
import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import 'shop_photo.dart';
import 'shop_model.dart';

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
        Row(children: [
          Icon(shop.reviewCount > 0 ? Icons.star_rounded : Icons.star_outline_rounded,
              size: 14, color: shop.reviewCount > 0 ? AppColors.star : AppColors.secondary),
          const SizedBox(width: 4),
          Expanded(child: Text(shop.reviewCount > 0
              ? '${shop.rating.toStringAsFixed(1)} (${shop.reviewCount})'
              : 'No reviews yet',
              style: const TextStyle(fontSize: 11, color: AppColors.secondary))),
        ]),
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
