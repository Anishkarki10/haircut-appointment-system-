// Builds the map markers for the shops and the customer's location.
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import '../../../constants/shared/app_colors.dart';
import '../../../constants/shared/service_catalog.dart';
import '../../../model/shared/shop_model.dart';
import '../../../utils/customer/map/customer_map_shop_utils.dart';

// Draw lightweight Flutter markers at the actual shop coordinates.
List<Marker> customerMapMarkers({
  required List<ShopModel> matchingShops,
  required ShopModel? selectedShop,
  required LatLng? location,
  required LatLng? searchedPoint,
  required bool isDemo,
  required ValueChanged<ShopModel> onSelect,
}) {
  final items = <Marker>[];
  // The blue dot is the device position, not a barber shop.
  if (location != null) {
    items.add(Marker(point: location, width: 34, height: 34,
      child: Center(child: Container(
        width: 20, height: 20,
        decoration: BoxDecoration(
          color: const Color(0xFF4285F4),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: const [BoxShadow(color: Color(0x554285F4), blurRadius: 8, spreadRadius: 4)],
        ),
      )),
    ));
  }
  // A searched place is a green navigation marker, not a bookable shop.
  if (searchedPoint != null) {
    items.add(Marker(point: searchedPoint, width: 36, height: 36,
      alignment: Alignment.topCenter,
      child: const Icon(Icons.location_on_rounded,
          color: AppColors.primary, size: 36),
    ));
  }
  // Keep the selected shop separate so its marker can be drawn above the other shops.
  final selected = selectedShop;
  // Draw the selected marker last so its highlight stays visible.
  final shops = [
    for (final shop in matchingShops)
      if (shop.placeId != selected?.placeId) shop,
    ?selected,
  ];
  for (final shop in shops) {
    // Highlight the pin for the currently selected shop.
    final active = shop.placeId == selected?.placeId;
    // Show the cheapest offered service at the salon's own prices.
    final price = isDemo
        ? shop.startingPrice
        : startingPriceFor(shop.services, shop.prices, shop.ownServices);
    final label = price == null
        ? 'Price not listed'
        : isDemo
        ? 'From £$price'
        : 'From ${formatRupees(price)}';
    items.add(Marker(
      point: mapShopPosition(shop),
      width: 118,
      height: 68,
      // Keep the pin above its real location, with the tip at the shop.
      alignment: Alignment.topCenter,
      child: GestureDetector(
        onTap: () => onSelect(shop),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.bottomCenter,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  constraints: const BoxConstraints(maxWidth: 118),
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(
                      color: active ? const Color(0xFFB3261E) : const Color(0xFFE0E0E0),
                    ),
                    boxShadow: const [
                      BoxShadow(color: Color(0x20000000), blurRadius: 3),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        shop.name.trim().isEmpty ? 'Barber shop' : shop.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.text,
                          fontWeight: FontWeight.w600,
                          fontSize: 11,
                          height: 1.15,
                        ),
                      ),
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFF555555),
                          fontWeight: FontWeight.w500,
                          fontSize: 10,
                          height: 1.15,
                        ),
                      ),
                    ],
                  ),
                ),
                // A slightly darker red shows which shop is selected.
                Icon(
                  Icons.location_on,
                  size: 28,
                  color: active ? const Color(0xFFB3261E) : const Color(0xFFEA4335),
                  shadows: const [
                    Shadow(color: Colors.white, blurRadius: 2),
                    Shadow(color: Color(0x33000000), blurRadius: 3),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ));
  }
  return items;
}