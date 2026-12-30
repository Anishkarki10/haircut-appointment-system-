// Used by Customer · Discover and Map.
// Tells the caller whether the search returned text, a shop or a place.
// Returns the chosen shop or place from the map search sheet.
import 'shop_model.dart';
import '../utils/customer/customer_place_search.dart';

// Discover and Map receive the same search result.
class CustomerMapSearchResult {
  const CustomerMapSearchResult({required this.query, this.shop, this.place});

  // Keep the search text along with the selected shop or place so Maps can restore the search.
  final String query;
  final ShopModel? shop;
  final CustomerPlace? place;
}