// One card for each shop in the discover list.
import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/service_catalog.dart';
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

  Widget imagePlaceholder() {
    return Container(
      width: 110,
      height: 140,
      color: AppColors.muted,
      child: const Icon(
        Icons.content_cut,
        color: AppColors.secondary,
      ),
    );
  }

  Widget shopImage() {
    if (shop.imageUrl.isEmpty) {
      return imagePlaceholder();
    }

    if (shop.imageUrl.startsWith('http')) {
      return Image.network(
        shop.imageUrl,
        width: 110,
        height: 140,
        fit: BoxFit.cover,
        errorBuilder: (_, error, stack) {
          return imagePlaceholder();
        },
      );
    }

    return Image.asset(
      shop.imageUrl,
      width: 110,
      height: 140,
      fit: BoxFit.cover,
      errorBuilder: (_, error, stack) {
        return imagePlaceholder();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: AppColors.border,
          ),
        ),
        child: Row(
          children: [
            shopImage(),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            shop.name,
                            style: const TextStyle(
                              color: AppColors.text,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: shop.isFavourite
                              ? 'Remove favourite'
                              : 'Add favourite',
                          onPressed: onFavouriteTap,
                          icon: Icon(
                            shop.isFavourite
                                ? Icons.favorite
                                : Icons.favorite_border,
                            color: shop.isFavourite
                                ? AppColors.danger
                                : AppColors.text,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        const Icon(
                          Icons.star,
                          color: AppColors.star,
                          size: 17,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '${shop.reviewCount > 0 ? '${shop.rating} (${shop.reviewCount})' : 'No reviews yet'} · ${shop.address}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.secondary,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    // Show distance only when the device location is available.
                    if (distanceLabel != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Text('$distanceLabel · straight line',
                            style: const TextStyle(color: AppColors.primary, fontSize: 12)),
                      ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          shop.startingPrice == null
                              ? 'Price not listed'
                              : 'From ${formatRupees(shop.startingPrice!)}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.text,
                          ),
                        ),
                        if (shop.crowdLevel != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.selected,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              shop.crowdLevel!,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        Text(
                          shop.nextSlot ?? 'No slots yet',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.secondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}