import 'package:latlong2/latlong.dart' show LatLng;

import '../../../constants/shared/service_catalog.dart';
import '../../../model/shared/shop_model.dart';
import '../../../repo/shared/review_repo.dart';
import '../../../utils/customer/customer_place_search.dart';
import '../../../utils/customer/customer_location.dart';

// Only filter information that is published by the barber.
enum ShopSort { recommended, nearby, lowestPrice, highestRated, mostReviewed }

class ShopFilters {
  const ShopFilters({
    this.sort = ShopSort.recommended,
    this.serviceIds = const [],
    this.maxPrice,
    this.favouritesOnly = false,
    this.minimumRating,
  });

  final ShopSort sort;
  final List<String> serviceIds;
  final int? maxPrice;
  final bool favouritesOnly;
  final double? minimumRating;
  bool get needsRatings => minimumRating != null ||
      sort == ShopSort.highestRated || sort == ShopSort.mostReviewed;

  int get activeCount {
    int count = 0;
    if (sort != ShopSort.recommended) count++;
    if (serviceIds.isNotEmpty) count++;
    if (maxPrice != null) count++;
    if (favouritesOnly) count++;
    if (minimumRating != null) count++;
    return count;
  }

  // Use the same catalog as the barber and booking screens.
  // A single barber must offer every selected service.
  int? priceFor(ShopModel shop) {
    if (serviceIds.isEmpty) return shop.displayPrice;
    int total = 0;
    for (final id in serviceIds.toSet()) {
      if (!shop.services.contains(id)) return null;
      final matches = serviceCatalog.where((service) => service.id == id);
      if (matches.isEmpty) return null;
      total += shop.priceOf(matches.first);
    }
    return total;
  }

  List<ShopModel> apply(List<ShopModel> shops, String search,
      {Map<String, ShopReviewFeed> ratings = const {}, LatLng? location}) {
    final results = <ShopModel>[];
    final prices = <ShopModel, int?>{};
    for (final shop in shops) {
      if (!matchesCustomerSearch(shop, search)) continue;
      if (!shop.acceptingClients) continue;
      final price = priceFor(shop);
      if (serviceIds.isNotEmpty && price == null) continue;
      if (maxPrice != null && (price == null || price > maxPrice!)) continue;
      if (favouritesOnly && !shop.isFavourite) continue;
      final feed = ratings[shop.placeId];
      if (minimumRating != null && (feed == null || feed.count == 0 ||
          feed.average < minimumRating!)) {
        continue;
      }
      if (sort == ShopSort.lowestPrice) prices[shop] = price;
      results.add(shop);
    }

    // The original Discover order is nearest first when GPS is available.
    if (sort == ShopSort.recommended) return results;
    final position = <ShopModel, int>{
      for (int i = 0; i < results.length; i++) results[i]: i,
    };
    // Nearby puts the closest shop first without changing the search radius.
    if (sort == ShopSort.nearby && location != null) {
      final distances = {
        for (final shop in results) shop: shopDistanceKm(location, shop),
      };
      results.sort((a, b) {
        final first = distances[a] ?? double.infinity;
        final second = distances[b] ?? double.infinity;
        final order = first.compareTo(second);
        return order == 0 ? position[a]!.compareTo(position[b]!) : order;
      });
    }
    if (sort == ShopSort.lowestPrice) {
      results.sort((a, b) {
        final aPrice = prices[a];
        final bPrice = prices[b];
        final originalOrder = position[a]!.compareTo(position[b]!);
        if (aPrice == null && bPrice == null) return originalOrder;
        if (aPrice == null) return 1;
        if (bPrice == null) return -1;
        final order = aPrice.compareTo(bPrice);
        return order == 0 ? originalOrder : order;
      });
    }
    if (sort == ShopSort.highestRated || sort == ShopSort.mostReviewed) {
      results.sort((a, b) {
        final x = ratings[a.placeId];
        final y = ratings[b.placeId];
        final byCount = (y?.count ?? 0).compareTo(x?.count ?? 0);
        final byRating = (y?.average ?? 0).compareTo(x?.average ?? 0);
        final first = sort == ShopSort.highestRated ? byRating : byCount;
        final second = sort == ShopSort.highestRated ? byCount : byRating;
        return first != 0 ? first : second != 0 ? second : position[a]!.compareTo(position[b]!);
      });
    }
    return results;
  }
}