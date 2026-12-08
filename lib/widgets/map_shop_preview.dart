import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import 'shop_model.dart';

// Preview for the shop selected on the map.
class MapShopPreview extends StatelessWidget {
  const MapShopPreview({
    super.key,
    required this.shop,
    required this.onBook,
    required this.onDirections,
  });

  final ShopModel shop;
  final VoidCallback onBook;
  final VoidCallback onDirections;

  Widget placeholder() {
    return const ColoredBox(
      color: AppColors.muted,
      child: Center(
        child: Icon(Icons.content_cut, color: AppColors.secondary, size: 28),
      ),
    );
  }

  Widget shopImage() {
    if (shop.imageUrl.isEmpty) return placeholder();

    if (shop.imageUrl.startsWith('http')) {
      return Image.network(
        shop.imageUrl,
        fit: BoxFit.cover,
        errorBuilder: (_, error, stack) => placeholder(),
      );
    }
    return Image.asset(
      shop.imageUrl,
      fit: BoxFit.cover,
      errorBuilder: (_, error, stack) => placeholder(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(color: Color(0x14000000), blurRadius: 20, offset: Offset(0, 4)),
        ],
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(width: 96, height: 116, child: shopImage()),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  shop.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.star_rounded, color: AppColors.star, size: 17),
                    const SizedBox(width: 3),
                    Expanded(
                      child: Text(
                        '${shop.rating.toStringAsFixed(1)} · ${shop.address}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppColors.secondary, fontSize: 11),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FilledButton(
                      onPressed: onBook,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text('Book'),
                    ),
                    TextButton.icon(
                      onPressed: onDirections,
                      icon: const Icon(Icons.near_me_outlined, size: 17),
                      label: const Text('Directions'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
