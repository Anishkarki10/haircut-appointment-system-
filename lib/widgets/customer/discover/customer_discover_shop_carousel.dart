// Shares the shop carousel and page indicator between Nearby and Recommended.
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

import '../../../constants/shared/app_colors.dart';
import '../../../model/shared/shop_model.dart';

import 'customer_discover_shop_card.dart';

// Used in both Nearby and Recommended.
class CustomerDiscoverShopCarousel extends StatefulWidget {
  const CustomerDiscoverShopCarousel({
    super.key,
    required this.shops,
    required this.location,
    required this.onOpen,
    required this.onHeart,
  });

  final List<ShopModel> shops;
  final LatLng? location;
  final ValueChanged<ShopModel> onOpen;
  final ValueChanged<ShopModel> onHeart;

  @override
  State<CustomerDiscoverShopCarousel> createState() =>
      _CustomerDiscoverShopCarouselState();
}

class _CustomerDiscoverShopCarouselState
    extends State<CustomerDiscoverShopCarousel> {
  final pageController = PageController(
    viewportFraction: 0.93,
    keepPage: false,
  );

  @override
  void dispose() {
    // Release the controllers and listeners when this object is disposed.
    pageController.dispose();
    super.dispose();
  }

  // Reuse the same shop card in both sections.
  Widget shopCard(int index, double height) {
    // Reuse CustomerDiscoverShopCard from customer_discover_shop_card.dart.
    return CustomerDiscoverShopCard(
      shop: widget.shops[index],
      location: widget.location,
      height: height,
      onOpen: widget.onOpen,
      onHeart: widget.onHeart,
    );
  }

  // Show animated dots below the shop cards.
  Widget pageIndicator() {
    return SmoothPageIndicator(
      controller: pageController,
      count: widget.shops.length,

      // Scroll the dots when there are many shops.
      effect: widget.shops.length > 5
          ? const ScrollingDotsEffect(
        activeDotColor: AppColors.primary,
        dotColor: Color(0xFFCEE2D9),
        dotHeight: 7,
        dotWidth: 7,
        spacing: 7,
        activeDotScale: 1.4,
        smallDotScale: 0.65,
        maxVisibleDots: 5,
      )
          : const ExpandingDotsEffect(
        activeDotColor: AppColors.primary,
        dotColor: Color(0xFFCEE2D9),
        dotHeight: 7,
        dotWidth: 7,
        spacing: 6,
        expansionFactor: 3,
      ),

      // Allow customers to tap a dot to change shops.
      onDotClicked: (index) {
        pageController.animateToPage(
          index,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeInOut,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.shops.isEmpty) {
      return const SizedBox.shrink();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        // Adjust the card size for different screens.
        final width = constraints.maxWidth;

        final height =
        (width * 0.48).clamp(135.0, 245.0).toDouble();

        final caption =
            24 + MediaQuery.textScalerOf(context).scale(17) * 3.25;

        return Column(
          children: [
            // Shop cards
            SizedBox(
              height: height + caption,
              child: widget.shops.length == 1
                  ? shopCard(0, height)
                  : PageView.builder(
                controller: pageController,
                padEnds: false,
                itemCount: widget.shops.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: shopCard(index, height),
                  );
                },
              ),
            ),

            // Hide the dots when only one shop is available.
            if (widget.shops.length > 1)
              Padding(
                padding: const EdgeInsets.only(
                  top: 14,
                  bottom: 10,
                ),
                child: pageIndicator(),
              ),

            const SizedBox(height: 6),
          ],
        );
      },
    );
  }
}