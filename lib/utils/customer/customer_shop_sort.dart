import '../../repo/customer/customer_review_repo.dart';
import '../../model/customer/customer_shop_model.dart';

// Available shop sorting options.
enum ShopSort {
  recommended,
  lowestPrice,
  highestRated,
  mostReviewed,
  highestPrice,
  nameAZ,
  nameZA,
}

// Sort a copy of the shop list without changing the original list.
List<ShopModel> sortBarberShops(
    List<ShopModel> shops, {
      required ShopSort sort,
      required int? Function(ShopModel shop) priceFor,
      Map<String, ShopReviewFeed> ratings = const {},
    }) {
  final results = List<ShopModel>.of(shops);

  // Keep the original Discover order for recommended sorting.
  if (sort == ShopSort.recommended) {
    return results;
  }

  // Preserve the original order when two shops have equal values.
  final originalPositions = <ShopModel, int>{
    for (int i = 0; i < results.length; i++)
      results[i]: i,
  };

  int originalOrder(ShopModel a, ShopModel b) {
    return originalPositions[a]!.compareTo(
      originalPositions[b]!,
    );
  }

  results.sort((a, b) {
    int comparison = 0;

    switch (sort) {
      case ShopSort.lowestPrice:
      case ShopSort.highestPrice:
        final aPrice = priceFor(a);
        final bPrice = priceFor(b);

        // Shops without published prices always appear last.
        if (aPrice == null && bPrice == null) {
          return originalOrder(a, b);
        }

        if (aPrice == null) return 1;
        if (bPrice == null) return -1;

        comparison = sort == ShopSort.lowestPrice
            ? aPrice.compareTo(bPrice)
            : bPrice.compareTo(aPrice);

        break;

      case ShopSort.highestRated:
      case ShopSort.mostReviewed:
        final aReview = ratings[a.placeId];
        final bReview = ratings[b.placeId];

        final byRating = (bReview?.average ?? 0)
            .compareTo(aReview?.average ?? 0);

        final byCount = (bReview?.count ?? 0)
            .compareTo(aReview?.count ?? 0);

        if (sort == ShopSort.highestRated) {
          comparison = byRating != 0 ? byRating : byCount;
        } else {
          comparison = byCount != 0 ? byCount : byRating;
        }

        break;

      case ShopSort.nameAZ:
      case ShopSort.nameZA:
        final aName = a.name.trim().toLowerCase();
        final bName = b.name.trim().toLowerCase();

        // Shops without a name always appear last.
        if (aName.isEmpty && bName.isEmpty) {
          return originalOrder(a, b);
        }

        if (aName.isEmpty) return 1;
        if (bName.isEmpty) return -1;

        comparison = sort == ShopSort.nameAZ
            ? aName.compareTo(bName)
            : bName.compareTo(aName);

        break;

      case ShopSort.recommended:
        return originalOrder(a, b);
    }

    return comparison == 0
        ? originalOrder(a, b)
        : comparison;
  });

  return results;
}