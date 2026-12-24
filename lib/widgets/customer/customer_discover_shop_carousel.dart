import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import '../../constants/shared/app_colors.dart';
import '../../model/shared/shop_model.dart';
import '../../utils/customer/customer_location.dart';
import '../../widgets/shared/review_widgets.dart';
import '../../widgets/shared/shop_photo.dart';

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

  Widget card(ShopModel shop, double height) {
    final distance = shopDistanceLabel(widget.location, shop);
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.border)),
      child: InkWell(
        onTap: () => widget.onOpen(shop),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(height: height, child: Stack(fit: StackFit.expand, children: [
            ShopPhoto(shop: shop),
            Positioned(top: 10, right: 10, child: IconButton(
              tooltip: shop.isFavourite ? 'Remove favourite' : 'Add favourite',
              style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: .90)),
              onPressed: () => widget.onHeart(shop),
              icon: AnimatedSwitcher(duration: const Duration(milliseconds: 180),
                  child: Icon(shop.isFavourite ? Icons.favorite : Icons.favorite_border_rounded,
                      key: ValueKey(shop.isFavourite),
                      color: shop.isFavourite ? AppColors.danger : AppColors.text)),
            )),
            if (distance != null)
              Positioned(left: 10, top: 13, child: DecoratedBox(
                decoration: const ShapeDecoration(color: Color(0xEDFFFFFF), shape: StadiumBorder()),
                child: Padding(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                    child: Text(distance, style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary))),
              )),
          ])),
          Expanded(child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Row(children: [
                Expanded(flex: 3, child: Text(shop.name, maxLines: 1,
                    overflow: TextOverflow.ellipsis, style: const TextStyle(
                        fontSize: 17, color: AppColors.text, fontWeight: FontWeight.w700))),
                const SizedBox(width: 6),
                Expanded(flex: 2, child: Align(alignment: Alignment.centerRight,
                  child: ClipRect(child: SizedBox(
                    height: MediaQuery.textScalerOf(context).scale(13) * 1.6 + 4,
                    child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight,
                        child: ShopRatingRow(barberId: shop.placeId, fontSize: 13)),
                  )),
                )),
              ]),
              const SizedBox(height: 4),
              Row(children: [
                const Icon(Icons.location_on_outlined, size: 15, color: AppColors.secondary),
                Expanded(child: Text(shop.address.isEmpty ? 'Address not listed' : shop.address,
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: AppColors.secondary))),
                const SizedBox(width: 6),
                Flexible(child: Text(shop.priceLabel, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
                        color: AppColors.primary))),
              ]),
            ]),
          )),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.shops.length;
    if (count == 0) return const SizedBox.shrink();
    final index = _index.clamp(0, count - 1);
    return LayoutBuilder(builder: (context, box) {
      final height = (box.maxWidth * .48).clamp(135.0, 245.0).toDouble();
      final caption = 24 + MediaQuery.textScalerOf(context).scale(17) * 3.25;
      return Column(children: [
        SizedBox(height: height + caption,
          child: count == 1 ? card(widget.shops.first, height) : PageView.builder(
            controller: _pages, padEnds: false, itemCount: count,
            onPageChanged: (page) => setState(() => _index = page),
            itemBuilder: (_, i) => Padding(
              padding: const EdgeInsets.only(right: 12),
              child: card(widget.shops[i], height),
            ),
          ),
        ),
        if (count > 1)
          Padding(padding: const EdgeInsets.symmetric(vertical: 12),
            child: count > 6 ? Text('${index + 1} / $count',
                style: const TextStyle(color: AppColors.secondary, fontSize: 12))
                : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < count; i++)
                AnimatedContainer(duration: const Duration(milliseconds: 180),
                    width: index == i ? 16 : 7, height: 7,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(10),
                        color: index == i ? AppColors.primary : AppColors.avatar)),
            ]),
          )
        else
          const SizedBox(height: 12),
      ]);
    });
  }
}