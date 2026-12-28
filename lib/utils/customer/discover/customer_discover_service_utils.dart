// Matches a service to its icon and price in Discover.
import 'package:flutter/material.dart';

import '../../../constants/shared/service_catalog.dart';
import '../../../model/shared/shop_model.dart';

// Use the same published services and prices as the shop filters.
Map<CatalogService, int> discoverStartingPrices(List<ShopModel> shops) {
  final prices = <CatalogService, int>{};
  for (final service in serviceCatalog) {
    for (final shop in shops) {
      if (!shop.services.contains(service.id)) continue;
      final price = shop.priceOf(service);
      // Keep the lowest published price found so far for each service.
      final lowest = prices[service];
      if (lowest == null || price < lowest) prices[service] = price;
    }
  }
  return prices;
}

IconData discoverServiceIcon(CatalogService service) {
  switch (service.id) {
    case 'haircut': return Icons.content_cut_rounded;
    case 'beard': return Icons.face_rounded;
    case 'colouring': return Icons.palette_outlined;
    case 'hair_wash': return Icons.shower_outlined;
    case 'facial_wash': return Icons.water_drop_outlined;
    case 'facial_treatment': return Icons.spa_outlined;
    case 'styling': return Icons.auto_awesome_outlined;
    case 'shaving': return Icons.face_retouching_natural;
    default: return Icons.brush_outlined;
  }
}