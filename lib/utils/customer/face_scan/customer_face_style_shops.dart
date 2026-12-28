// US21: Match real salon services to the selected hairstyle.
import 'package:latlong2/latlong.dart';

import '../../../constants/shared/service_catalog.dart';
import '../../../model/customer/face_scan/customer_haircut_style.dart';
import '../../../model/shared/shop_model.dart';
import '../customer_location.dart';

class CustomerStyleShopMatch {
  const CustomerStyleShopMatch(this.shop, this.service, this.distance, this.exact);
  final ShopModel shop;
  final CatalogService service;
  final double distance;
  final bool exact;
}

// Ignore spaces and punctuation, but do not treat every haircut as a style match.
String _normalise(String text) =>
    text.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();

List<CustomerStyleShopMatch> findCustomerStyleShops({
  required CustomerHaircutStyle style,
  required List<ShopModel> shops,
  required LatLng? location,
  required double radius,
}) {
  if (location == null) return [];
  final matches = <CustomerStyleShopMatch>[];
  final names = <String>{
    for (final alias in [...style.aliases, style.name]) ...[
      _normalise(alias), '${_normalise(alias)} haircut', '${_normalise(alias)} style',
    ],
  };

  // Reuse the Discover distance calculation and published service list.
  for (final shop in shops) {
    final distance = shopDistanceKm(location, shop);
    if (!shop.acceptingClients || distance == null || distance > radius) continue;
    CatalogService? exact;
    CatalogService? haircut;
    for (final service in shop.offeredServices) {
      if (names.contains(_normalise(service.name))) exact ??= service;
      if (service.id == 'haircut') haircut = service;
    }
    if (exact != null) {
      matches.add(CustomerStyleShopMatch(shop, exact, distance, true));
    } else if (haircut != null) {
      // General haircut shops are alternatives, not confirmed style providers.
      matches.add(CustomerStyleShopMatch(shop, haircut, distance, false));
    }
  }
  // Confirmed matches first, then nearest shops inside each group.
  matches.sort((a, b) {
    if (a.exact != b.exact) return a.exact ? -1 : 1;
    return a.distance.compareTo(b.distance);
  });
  return matches;
}
