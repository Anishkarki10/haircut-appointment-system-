import 'dart:ui';

import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/service_catalog.dart';
import '../repo/customer_review_repo.dart';
import '../utils/customer_place_search.dart';
import '../utils/shop_sort.dart';
import 'shop_model.dart';

// Keep ShopSort available to existing screens.
export '../utils/shop_sort.dart' show ShopSort;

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

  bool get needsRatings =>
      minimumRating != null ||
          sort == ShopSort.highestRated ||
          sort == ShopSort.mostReviewed;

  int get activeCount {
    int count = 0;

    if (sort != ShopSort.recommended) count++;
    if (serviceIds.isNotEmpty) count++;
    if (maxPrice != null) count++;
    if (favouritesOnly) count++;
    if (minimumRating != null) count++;

    return count;
  }

  // Calculate the price of the selected services.
  int? priceFor(ShopModel shop) {
    if (serviceIds.isEmpty) {
      return shop.displayPrice;
    }

    int total = 0;

    for (final id in serviceIds.toSet()) {
      if (!shop.services.contains(id)) {
        return null;
      }

      final matches = serviceCatalog.where(
            (service) => service.id == id,
      );

      if (matches.isEmpty) return null;

      total += shop.priceOf(matches.first);
    }

    return total;
  }

  List<ShopModel> apply(
      List<ShopModel> shops,
      String search, {
        Map<String, ShopReviewFeed> ratings = const {},
      }) {
    final results = <ShopModel>[];
<<<<<<< HEAD

=======
    final prices = <ShopModel, int?>{};
>>>>>>> a2c6c2d9c99482acbc55b550912cab2467b1494d
    for (final shop in shops) {
      if (!matchesCustomerSearch(shop, search)) continue;
      if (!shop.acceptingClients) continue;

      final price = priceFor(shop);

      if (serviceIds.isNotEmpty && price == null) continue;

      if (maxPrice != null &&
          (price == null || price > maxPrice!)) {
        continue;
      }

      if (favouritesOnly && !shop.isFavourite) continue;

      final feed = ratings[shop.placeId];
<<<<<<< HEAD

      if (minimumRating != null &&
          (feed == null ||
              feed.count == 0 ||
              feed.average < minimumRating!)) {
        continue;
      }

      results.add(shop);
    }

    // US49: Apply sorting after all filters.
    return sortBarberShops(
      results,
      sort: sort,
      priceFor: priceFor,
      ratings: ratings,
    );
=======
      if (minimumRating != null && (feed == null || feed.count == 0 ||
          feed.average < minimumRating!)) continue;
      if (sort == ShopSort.lowestPrice) prices[shop] = price;
      results.add(shop);
    }

    // The original Discover order is nearest first when GPS is available.
    if (sort == ShopSort.recommended) return results;
    final position = <ShopModel, int>{
      for (int i = 0; i < results.length; i++) results[i]: i,
    };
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
>>>>>>> a2c6c2d9c99482acbc55b550912cab2467b1494d
  }
}

class ShopFilterSheet extends StatefulWidget {
  const ShopFilterSheet({
    super.key,
    required this.shops,
    required this.searchQuery,
    required this.initialFilters,
  });

  final List<ShopModel> shops;
  final String searchQuery;
  final ShopFilters initialFilters;

  @override
  State<ShopFilterSheet> createState() =>
      _ShopFilterSheetState();
}

class _ShopFilterSheetState extends State<ShopFilterSheet> {
  late ShopSort sort;
  late List<String> serviceIds;
  late int? maxPrice;
  late bool favouritesOnly;
  late double? minimumRating;

  @override
  void initState() {
    super.initState();

    final initial = widget.initialFilters;

    sort = initial.sort;
    serviceIds = List.of(initial.serviceIds);
    maxPrice = initial.maxPrice;
    favouritesOnly = initial.favouritesOnly;
    minimumRating = initial.minimumRating;
  }

  ShopFilters get selectedFilters => ShopFilters(
    sort: sort,
    serviceIds: List.of(serviceIds),
    maxPrice: maxPrice,
    favouritesOnly: favouritesOnly,
    minimumRating: minimumRating,
  );

  void resetFilters() {
    setState(() {
      sort = ShopSort.recommended;
      serviceIds = [];
      maxPrice = null;
      favouritesOnly = false;
      minimumRating = null;
    });
  }

  int get budgetUpper {
    int highest = maxPrice ?? 0;

    for (final shop in widget.shops) {
      final price = selectedFilters.priceFor(shop);

      if (price != null && price > highest) {
        highest = price;
      }
    }

    return ((highest + 49) ~/ 50 + 1) * 50;
  }

  Widget serviceGroup(String title, List<String> ids) {
    final services = serviceCatalog
        .where((s) => ids.contains(s.id))
        .toList();

    if (services.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.secondary,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final service in services)
                FilterChip(
                  label: Text(service.name),
                  selected: serviceIds.contains(service.id),
                  onSelected: (checked) => setState(() {
                    if (checked) {
                      serviceIds.add(service.id);
                    } else {
                      serviceIds.remove(service.id);
                    }
                  }),
                  showCheckmark: true,
                  checkmarkColor: AppColors.primary,
                  backgroundColor:
                  Colors.white.withValues(alpha: 0.72),
                  selectedColor:
                  AppColors.avatar.withValues(alpha: 0.85),
                  side: BorderSide(
                    color: serviceIds.contains(service.id)
                        ? AppColors.primary.withValues(alpha: 0.4)
                        : AppColors.border,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  labelStyle: TextStyle(
                    fontSize: 12,
                    color: serviceIds.contains(service.id)
                        ? AppColors.primary
                        : AppColors.text,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget sectionTitle(IconData icon, String title) {
    return Row(
      children: [
        Icon(
          icon,
          size: 17,
          color: AppColors.primary,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
        ),
      ],
    );
  }

  Widget sectionCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.9),
        ),
      ),
      child: child,
    );
  }

  Widget sortChip(String label, ShopSort value) {
    final selected = sort == value;

    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => sort = value),
      showCheckmark: false,
      backgroundColor: Colors.white.withValues(alpha: 0.7),
      selectedColor: AppColors.avatar,
      side: BorderSide(
        color: selected
            ? AppColors.primary.withValues(alpha: 0.4)
            : AppColors.border,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      labelStyle: TextStyle(
        fontSize: 12,
        color: selected
            ? AppColors.primary
            : AppColors.secondary,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget budgetCard() {
    final upper = budgetUpper;

    final label =
    maxPrice == null ? 'Any price' : formatRupees(maxPrice!);

    return sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: sectionTitle(
                  Icons.payments_outlined,
                  'Budget',
                ),
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            serviceIds.isEmpty
                ? 'Based on the price displayed on each shop card.'
                : 'Combined price of selected services at each salon.',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.secondary,
            ),
          ),
          Slider(
            min: 0,
            max: upper.toDouble(),
            divisions: upper ~/ 50,
            value: (maxPrice ?? upper).toDouble(),
            label: label,
            activeColor: AppColors.primary,
            inactiveColor: AppColors.avatar,
            onChanged: (value) => setState(() {
              final amount = value.round();

              maxPrice = amount >= upper ? null : amount;
            }),
          ),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Rs. 0',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.secondary,
                ),
              ),
              Text(
                'No limit',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.secondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = selectedFilters
        .apply(widget.shops, widget.searchQuery)
        .length;

    final radius = BorderRadius.circular(26);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
        child: ClipRRect(
          borderRadius: radius,
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: 14,
              sigmaY: 14,
            ),
            child: Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.86,
              ),
              decoration: BoxDecoration(
                borderRadius: radius,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.background.withValues(alpha: 0.96),
                    AppColors.avatar.withValues(alpha: 0.94),
                  ],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.9),
                ),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final header = <Widget>[
                    const SizedBox(height: 10),
                    Container(
                      width: 34,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.disabled,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        16, 12, 12, 10,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.avatar,
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: const Icon(
                              Icons.tune_rounded,
                              color: AppColors.primary,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Filters',
                                  style: TextStyle(
                                    fontSize: 21,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.text,
                                  ),
                                ),
                                Text(
                                  'Find the right barber',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.secondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: resetFilters,
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.primary,
                            ),
                            child: const Text('Reset'),
                          ),
                        ],
                      ),
                    ),
                  ];

                  final content = Padding(
                    padding: const EdgeInsets.fromLTRB(
                      14, 0, 14, 10,
                    ),
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        sectionCard(
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              sectionTitle(
                                Icons.sort_rounded,
                                'Sort by',
                              ),
                              const SizedBox(height: 8),

                              // US49: All shop sorting options.
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  sortChip(
                                    'Recommended',
                                    ShopSort.recommended,
                                  ),
                                  sortChip(
                                    'Price: low to high',
                                    ShopSort.lowestPrice,
                                  ),
                                  sortChip(
                                    'Price: high to low',
                                    ShopSort.highestPrice,
                                  ),
                                  sortChip(
                                    'Highest rated',
                                    ShopSort.highestRated,
                                  ),
                                  sortChip(
                                    'Most reviewed',
                                    ShopSort.mostReviewed,
                                  ),
                                  sortChip(
                                    'Name: A–Z',
                                    ShopSort.nameAZ,
                                  ),
                                  sortChip(
                                    'Name: Z–A',
                                    ShopSort.nameZA,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Recommended keeps nearby shops first when location is available. Ratings are from verified reviews.',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.secondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        sectionCard(
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              sectionTitle(
                                Icons.star_outline_rounded,
                                'Minimum rating',
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                children: [
                                  ChoiceChip(
                                    label: const Text('Any'),
                                    selected: minimumRating == null,
                                    onSelected: (_) => setState(
                                          () => minimumRating = null,
                                    ),
                                  ),
                                  for (final value in [3.0, 4.0, 4.5])
                                    ChoiceChip(
                                      label: Text('$value+ stars'),
                                      selected: minimumRating == value,
                                      onSelected: (_) => setState(
                                            () => minimumRating = value,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              sectionTitle(
                                Icons.content_cut_rounded,
                                'Services',
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Show barbers offering all selected services.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.secondary,
                                ),
                              ),
                              serviceGroup(
                                'Hair',
                                [
                                  'haircut',
                                  'styling',
                                  'colouring',
                                  'hair_wash',
                                ],
                              ),
                              serviceGroup(
                                'Beard & shave',
                                ['beard', 'shaving'],
                              ),
                              serviceGroup(
                                'Face care',
                                ['facial_wash', 'facial_treatment'],
                              ),
                              serviceGroup(
                                'More',
                                [
                                  for (final s in serviceCatalog)
                                    if (![
                                      'haircut',
                                      'styling',
                                      'colouring',
                                      'hair_wash',
                                      'beard',
                                      'shaving',
                                      'facial_wash',
                                      'facial_treatment',
                                    ].contains(s.id))
                                      s.id,
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        budgetCard(),
                        const SizedBox(height: 10),
                        sectionCard(
                          child: SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            secondary: const Icon(
                              Icons.favorite_border_rounded,
                              color: AppColors.primary,
                              size: 21,
                            ),
                            title: const Text(
                              'Favourites only',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.text,
                              ),
                            ),
                            subtitle: const Text(
                              'Show your saved shops',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.secondary,
                              ),
                            ),
                            value: favouritesOnly,
                            activeThumbColor: AppColors.primary,
                            onChanged: (value) => setState(
                                  () => favouritesOnly = value,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Choose a date and time when booking to check live availability.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.secondary,
                          ),
                        ),
                      ],
                    ),
                  );

                  final footer = Padding(
                    padding: const EdgeInsets.fromLTRB(
                      14, 8, 14, 14,
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          padding: const EdgeInsets.symmetric(
                            vertical: 12,
                            horizontal: 12,
                          ),
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        onPressed: () => Navigator.pop(
                          context,
                          selectedFilters,
                        ),
                        child: Text(
                          selectedFilters.needsRatings
                              ? 'Apply filters'
                              : 'Show $count ${count == 1 ? 'shop' : 'shops'}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  );

                  if (constraints.maxHeight < 360 ||
                      MediaQuery.textScalerOf(context).scale(14) > 20) {
                    return SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [...header, content, footer],
                      ),
                    );
                  }

                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ...header,
                      Flexible(
                        child: SingleChildScrollView(
                          child: content,
                        ),
                      ),
                      footer,
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}