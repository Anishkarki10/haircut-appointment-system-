import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import '../../constants/shared/app_colors.dart';
import '../../model/shared/shop_model.dart';
import 'customer_discover_shop_card.dart';

// Each section keeps its own page when the customer swipes.
class CustomerDiscoverShopCarousel extends StatefulWidget {
  const CustomerDiscoverShopCarousel({super.key, required this.shops, required this.location,
    required this.onOpen, required this.onHeart});
  final List<ShopModel> shops;
  final LatLng? location;
  final ValueChanged<ShopModel> onOpen;
  final ValueChanged<ShopModel> onHeart;

  @override
  State<CustomerDiscoverShopCarousel> createState() => _CustomerDiscoverShopCarouselState();
}

class _CustomerDiscoverShopCarouselState extends State<CustomerDiscoverShopCarousel> {
  final _pages = PageController(viewportFraction: .93, keepPage: false);
  int _index = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Widget shopCard(int index, double height) {
    return CustomerDiscoverShopCard(
      shop: widget.shops[index],
      location: widget.location,
      height: height,
      onOpen: widget.onOpen,
      onHeart: widget.onHeart,
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.shops.length;
    if (count == 0) return const SizedBox.shrink();

    // Leave room for larger text below each photo.
    return LayoutBuilder(builder: (context, constraints) {
      final width = constraints.maxWidth;
      final height = (width * 0.48).clamp(135.0, 245.0).toDouble();
      final caption = 24 + MediaQuery.textScalerOf(context).scale(17) * 3.25;
      final page = _index < count ? _index + 1 : count;

      return Column(children: [
        SizedBox(
          height: height + caption,
          child: count == 1 ? shopCard(0, height) : PageView.builder(
            controller: _pages,
            padEnds: false,
            itemCount: count,
            onPageChanged: (index) => setState(() => _index = index),
            itemBuilder: (context, index) {
              return Padding(
                padding: const EdgeInsets.only(right: 12),
                child: shopCard(index, height),
              );
            },
          ),
        ),
        if (count > 1)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text('$page / $count',
                style: const TextStyle(color: AppColors.secondary, fontSize: 12)),
          ),
        const SizedBox(height: 6),
      ]);
    });
  }
}