// Displays a shop photo with loading, fallback and full screen options.
import 'package:flutter/material.dart';

import '../../constants/shared/app_colors.dart';
import '../../constants/shared/app_images.dart';
import '../../screens/customer/barber_details_and_photo/customer_shop_photo_screen.dart';
import '../../model/shared/shop_model.dart';

class ShopPhoto extends StatelessWidget {
  const ShopPhoto({
    super.key,
    required this.shop,
    this.enableFullScreen = false,
  });

  final ShopModel shop;
  final bool enableFullScreen;

  // Open the shop photo in full-screen mode.
  void openFullScreen(
      BuildContext context,
      ImageProvider provider,
      ) {
    Navigator.of(context).push(
      MaterialPageRoute(
        // Reuse FullScreenShopPhoto from customer_shop_photo_screen.dart.
        builder: (_) => FullScreenShopPhoto(
          imageProvider: provider,
        ),
      ),
    );
  }

  // Display when the shop has no valid photo.
  Widget placeholder() {
    return const ColoredBox(
      color: AppColors.avatar,
      child: Center(
        child: Icon(
          Icons.content_cut,
          color: AppColors.primary,
          size: 28,
        ),
      ),
    );
  }

  // Display while the image is loading.
  Widget loadingPlaceholder() {
    return const ColoredBox(
      color: AppColors.muted,
      child: Center(
        child: Icon(
          Icons.image_outlined,
          color: AppColors.disabled,
          size: 28,
        ),
      ),
    );
  }

  // Fade in newly loaded images.
  Widget photoFrame(
      BuildContext context,
      Widget child,
      int? frame,
      bool wasSynchronouslyLoaded,
      ) {
    if (wasSynchronouslyLoaded) {
      return child;
    }

    if (frame == null) {
      return loadingPlaceholder();
    }

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      child: child,
      builder: (context, opacity, child) {
        return ColoredBox(
          color: AppColors.muted,
          child: Opacity(
            opacity: opacity,
            child: child,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // Read both possible image formats from the shop model.
    final bytes = shop.shopPhoto;
    final image = shop.imageUrl.trim();

    ImageProvider provider;

    // Prefer the actual photo uploaded by the barber.
    if (bytes != null && bytes.isNotEmpty) {
      provider = MemoryImage(bytes);
    } else if (image.isEmpty ||
        image == AppImages.placeholder) {
      return placeholder();
    } else if (image.startsWith('https://') ||
        image.startsWith('http://')) {
      provider = NetworkImage(image);
    } else {
      provider = AssetImage(image);
    }

    return Image(
      image: provider,
      fit: BoxFit.cover,
      frameBuilder: (
          context,
          child,
          frame,
          wasSynchronouslyLoaded,
          ) {
        final photo = photoFrame(
          context,
          child,
          frame,
          wasSynchronouslyLoaded,
        );

        // US50: Only allow full-screen viewing of loaded photos.
        if (!enableFullScreen ||
            (frame == null && !wasSynchronouslyLoaded)) {
          return photo;
        }

        return Semantics(
          button: true,
          label: 'View full-screen shop photo',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => openFullScreen(
              context,
              provider,
            ),
            child: photo,
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) {
        return placeholder();
      },
    );
  }
}