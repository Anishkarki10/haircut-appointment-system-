import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_images.dart';
import 'shop_model.dart';

// The map and list share the same shop card.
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
      color: AppColors.avatar,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.content_cut, size: 32, color: AppColors.primary),
            SizedBox(height: 8),
            Text('Barber shop', style: TextStyle(
              color: AppColors.primary, fontSize: 10, fontWeight: FontWeight.w600,
            )),
          ],
        ),
      ),
    );
  }

  Widget shopImage() {
    final image = shop.imageUrl.trim();
    if (image.isEmpty || image == AppImages.placeholder) return placeholder();
    if (image.startsWith('http')) {
      return Image.network(image, fit: BoxFit.cover,
          errorBuilder: (_, error, stack) => placeholder());
    }
    return Image.asset(image, fit: BoxFit.cover,
        errorBuilder: (_, error, stack) => placeholder());
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
        boxShadow: const [BoxShadow(
          color: Color(0x14000000), blurRadius: 16, offset: Offset(0, 4),
        )],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(width: 78, height: 78, child: shopImage()),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(shop.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppColors.text, fontSize: 18,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(Icons.star_rounded, color: AppColors.star, size: 16),
                        const SizedBox(width: 3),
                        Expanded(child: Text(
                          '${shop.rating.toStringAsFixed(1)} (${shop.reviewCount} reviews)',
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: AppColors.secondary, fontSize: 12),
                        )),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(shop.address, maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppColors.secondary, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: onBook,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 44),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                  ),
                  child: const Text('Book'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onDirections,
                  icon: const Icon(Icons.near_me_outlined, size: 17),
                  label: const Text('Directions'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    side: const BorderSide(color: AppColors.primary),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
