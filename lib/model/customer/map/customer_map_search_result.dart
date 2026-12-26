import '../../shared/shop_model.dart';
import '../../../utils/customer/customer_place_search.dart';

// Discover and Map receive the same search result.
class CustomerMapSearchResult {
  const CustomerMapSearchResult({required this.query, this.shop, this.place});

  final String query;
  final ShopModel? shop;
  final CustomerPlace? place;
}