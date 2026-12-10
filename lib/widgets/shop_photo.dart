import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_images.dart';
import 'shop_model.dart';

// Shared photo for Discover, map previews and the barber's photo screen.
class ShopPhoto extends StatelessWidget {
  const ShopPhoto({super.key, required this.shop});

  final ShopModel shop;

  Widget placeholder() {
    return const ColoredBox(
      color: AppColors.avatar,
      child: Center(
        child: Icon(Icons.content_cut, color: AppColors.primary, size: 28),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Prefer the actual photo uploaded by the barber.
    final bytes = shop.shopPhoto;
    if (bytes != null && bytes.isNotEmpty) {
      return Image.memory(bytes, fit: BoxFit.cover,
          errorBuilder: (_, error, stack) => placeholder());
    }

    // Older listings may still have an image URL or a local asset.
    final image = shop.imageUrl.trim();
    if (image.isEmpty || image == AppImages.placeholder) return placeholder();
    if (image.startsWith('https://') || image.startsWith('http://')) {
      return Image.network(image, fit: BoxFit.cover,
          errorBuilder: (_, error, stack) => placeholder());
    }
    return Image.asset(image, fit: BoxFit.cover,
        errorBuilder: (_, error, stack) => placeholder());
  }
}
