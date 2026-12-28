// Displays the photo, name, rating, distance and price of a shop.
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import '../../../constants/shared/app_colors.dart';
import '../../../model/shared/shop_model.dart';
import '../../../utils/customer/customer_location.dart';
import '../../../widgets/shared/review_widgets.dart';
import '../../../widgets/shared/shop_photo.dart';

// Nearby and Recommended show the same shop details.
class CustomerDiscoverShopCard extends StatelessWidget {
  const CustomerDiscoverShopCard({
    super.key,
    required this.shop,
    required this.location,
    required this.height,
    required this.onOpen,
    required this.onHeart,
  });

  final ShopModel shop;
  final LatLng? location;
  final double height;
  final ValueChanged<ShopModel> onOpen;
  final ValueChanged<ShopModel> onHeart;

  @override
  Widget build(BuildContext context) {
    final distance = shopDistanceLabel(location, shop);
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.border)),
      child: InkWell(
        onTap: () => onOpen(shop),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(height: height, child: Stack(fit: StackFit.expand, children: [
            // Reuse ShopPhoto from shop_photo.dart.
            ShopPhoto(shop: shop),
            Positioned(top: 10, right: 10, child: IconButton(
              tooltip: shop.isFavourite ? 'Remove favourite' : 'Add favourite',
              style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: .90)),
              onPressed: () => onHeart(shop),
              icon: Icon(
                shop.isFavourite ? Icons.favorite : Icons.favorite_border_rounded,
                color: shop.isFavourite ? AppColors.danger : AppColors.text,
              ),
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
                        // Reuse ShopRatingRow from review_widgets.dart.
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
}