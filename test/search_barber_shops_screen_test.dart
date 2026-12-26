import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:haircut_appointment_booking_system/repo/shared/review_repo.dart';
import 'package:haircut_appointment_booking_system/widgets/customer/discover/customer_shop_filter_sheet.dart';
import 'package:haircut_appointment_booking_system/model/shared/shop_model.dart';

ShopModel shop(String id, {
  int price = 400, bool saved = true, double latitude = 27.7,
}) => ShopModel(
  placeId: id, name: 'Green $id', address: 'Sukedhara',
  latitude: latitude, longitude: 85.3, services: const ['haircut'],
  prices: {'haircut': price}, isFavourite: saved,
);

void main() {
  test('Search matches middle text and location regardless of case', () {
    final shops = [shop('North'), shop('West')];
    expect(const ShopFilters().apply(shops, 'OrT'), [shops.first]);
    expect(const ShopFilters().apply(shops, 'SUKEDHARA'), shops);
  });

  test('All sort modes respect filters and preserve ties with saved ratings', () {
    final shops = [shop('Z'), shop('A'), shop('B', saved: false),
      shop('C', price: 650), shop('D')];
    final ratings = {
      for (final s in shops)
        s.placeId: ShopReviewFeed([
          CustomerReview(id: s.placeId, rating: s.placeId == 'D' ? 2 : 5,
              comment: '', createdAt: null),
        ], isCached: true),
    };
    for (final sort in ShopSort.values) {
      final filters = ShopFilters(sort: sort, serviceIds: const ['haircut'],
          favouritesOnly: true, maxPrice: 500, minimumRating: 4);
      expect(filters.apply(shops, '', ratings: ratings), shops.take(2).toList());
    }
  });

  test('Lowest price sorts by the shop price and keeps equal prices in order', () {
    final shops = [shop('Z', price: 500), shop('B'), shop('A')];
    const filters = ShopFilters(sort: ShopSort.lowestPrice, serviceIds: ['haircut']);
    expect(filters.apply(shops, ''), [shops[1], shops[2], shops[0]]);
  });

  test('Nearby sorts shops by distance from the selected location', () {
    final far = shop('Far', latitude: 27.8);
    final near = shop('Near', latitude: 27.71);
    final shops = [far, near];
    const filters = ShopFilters(sort: ShopSort.nearby);

    expect(filters.apply(shops, '', location: const LatLng(27.7, 85.3)),
        [near, far]);
    expect(filters.apply(shops, ''), shops);
  });

  test('Rating and review count can produce different orders', () {
    final shops = [shop('First'), shop('Second')];
    ShopReviewFeed feed(List<int> stars) => ShopReviewFeed([
      for (var i = 0; i < stars.length; i++)
        CustomerReview(id: 'r$i', rating: stars[i], comment: '', createdAt: null),
    ], isCached: true);
    final ratings = {'First': feed([4, 4]), 'Second': feed([5])};
    const best = ShopFilters(sort: ShopSort.highestRated);
    const popular = ShopFilters(sort: ShopSort.mostReviewed);
    expect(best.apply(shops, '', ratings: ratings), [shops[1], shops[0]]);
    expect(popular.apply(shops, '', ratings: ratings), [shops[0], shops[1]]);
  });
}