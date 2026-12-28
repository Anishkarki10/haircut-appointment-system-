// Displays the selected shop with directions, booking and detail actions.
import 'package:flutter/material.dart';

import '../../../constants/shared/app_colors.dart';
import '../../shared/shop_photo.dart';
import '../../../model/shared/shop_model.dart';
import '../../shared/review_widgets.dart';

// The map and list both use this card to show a shop.
class CustomerMapShopPreview extends StatelessWidget {
  const CustomerMapShopPreview({
    super.key,
    required this.shop,
    required this.onBook,
    required this.onDirections,
    this.onClose,
    this.onViewMap,
    this.isDemo = false,
    this.distanceLabel,
  });

  final ShopModel shop;
  final VoidCallback onBook;
  final VoidCallback onDirections;
  final VoidCallback? onClose;
  final VoidCallback? onViewMap;
  final bool isDemo;
  final String? distanceLabel;

  // Use the haircut price for real listings and retain the old demo format.
  String get priceLabel {
    // Use the actual published price for a real shop.
    if (!isDemo) return shop.priceLabel;
    final price = shop.startingPrice;
    return price == null ? 'Services not listed' : 'From £$price';
  }

  // Discover and the map use the same uploaded shop photo.
  Widget shopImage() => ShopPhoto(shop: shop);

  // Don't display a zero-star rating when the shop has no reviews yet.
  Widget ratingRow() {
    // Reuse ShopRatingRow from review_widgets.dart for the live shop rating.
    if (!isDemo) return ShopRatingRow(barberId: shop.placeId);
    final hasReviews = shop.reviewCount > 0 && shop.rating > 0;
    return Row(
      children: [
        Icon(
          hasReviews ? Icons.star_rounded : Icons.star_outline_rounded,
          color: hasReviews ? AppColors.star : AppColors.secondary,
          size: 16,
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            hasReviews
                ? '${shop.rating.toStringAsFixed(1)} (${shop.reviewCount})'
                : 'No reviews yet',
            style: const TextStyle(color: AppColors.secondary, fontSize: 12),
          ),
        ),
      ],
    );
  }

  // Group the photo, name, rating and price in one compact row.
  Widget shopDetails() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(width: 76, height: 84, child: shopImage()),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                shop.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              ratingRow(),
              const SizedBox(height: 4),
              Text(
                shop.address.trim().isEmpty ? 'Address not listed' : shop.address,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.secondary, fontSize: 12),
              ),
              // Show the straight-line distance from the customer's location.
              if (distanceLabel != null)
                Text('$distanceLabel · straight line', style: const TextStyle(
                    color: AppColors.secondary, fontSize: 12)),
              const SizedBox(height: 5),
              Text(
                priceLabel,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (isDemo)
                const Text(
                  'Sample shop',
                  style: TextStyle(color: AppColors.secondary, fontSize: 11),
                ),
            ],
          ),
        ),
        // Only the map preview needs a close button.
        if (onClose != null)
          IconButton(
            tooltip: 'Close shop preview',
            onPressed: onClose,
            icon: const Icon(Icons.close_rounded, color: AppColors.secondary),
          )
        // A list card can take the customer straight to its map marker.
        else if (onViewMap != null)
          IconButton(
            tooltip: 'View this shop on map',
            onPressed: onViewMap,
            icon: const Icon(Icons.location_on_outlined, color: AppColors.primary),
          ),
      ],
    );
  }

  // Keep the existing actions. The buttons can wrap on smaller screens.
  Widget shopActions() {
    return OverflowBar(
      spacing: 8,
      overflowSpacing: 6,
      children: [
        FilledButton(
          onPressed: onBook,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.surface,
            minimumSize: const Size(88, 44),
            shape: const StadiumBorder(),
          ),
          child: const Text('Book'),
        ),
        OutlinedButton.icon(
          onPressed: onDirections,
          icon: const Icon(Icons.near_me_outlined, size: 17),
          label: const Text('Directions'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primary,
            side: const BorderSide(color: AppColors.border),
            minimumSize: const Size(0, 44),
            shape: const StadiumBorder(),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    // Keep the card consistent with the rest of the customer screens.
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x10000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          shopDetails(),
          const SizedBox(height: 10),
          shopActions(),
        ],
      ),
    );
  }
}