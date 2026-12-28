// Filters and orders the shops displayed on the map.
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import '../../../model/shared/shop_model.dart';
import '../customer_location.dart';
import '../customer_place_search.dart';

// Use the saved shop point for pins, camera movement and map bounds.
LatLng mapShopPosition(ShopModel shop) => LatLng(shop.latitude, shop.longitude);

// Only published shops with a valid location can appear on the map.
List<ShopModel> mapSearchableShops(List<ShopModel> shops) {
  return shops.where(hasShopLocation).toList();
}

// Filters shops using the current map search.
List<ShopModel> mapMatchingShops(List<ShopModel> shops, String query) {
  return mapSearchableShops(shops)
      .where((shop) => matchesCustomerSearch(shop, query)).toList();
}

// The list only shows shops within the visible map area.
List<ShopModel> mapVisibleShops(
    List<ShopModel> shops, LatLngBounds? bounds, LatLng? location) {
  final visible = shops.where((shop) {
    return hasShopLocation(shop) &&
        (bounds == null || bounds.contains(mapShopPosition(shop)));
  }).toList();

  if (location != null) {
    visible.sort((a, b) => shopDistanceKm(location, a)!
        .compareTo(shopDistanceKm(location, b)!));
  }
  return visible;
}