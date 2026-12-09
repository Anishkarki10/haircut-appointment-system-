// Filters are shared by the sheet and the discover page.
import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/service_catalog.dart';
import 'shop_model.dart';

// Sort options supported by the current ShopModel.
enum ShopSort { recommended, highestRated, lowestPrice, mostReviewed }

// The selected filters and the reusable filtering logic.
class ShopFilters {
  const ShopFilters({
    this.sort = ShopSort.recommended,
    this.maxPrice,
    this.minRating = 0,
    this.crowdLevel,
    this.hasNextSlot = false,
    this.favouritesOnly = false,
  });

  final ShopSort sort;
  final int? maxPrice;
  final double minRating;
  final String? crowdLevel;
  final bool hasNextSlot;
  final bool favouritesOnly;

  // Count only the filters that are switched on.
  int get activeCount {
    int count = 0;
    if (sort != ShopSort.recommended) count++;
    if (maxPrice != null) count++;
    if (minRating > 0) count++;
    if (crowdLevel != null) count++;
    if (hasNextSlot) count++;
    if (favouritesOnly) count++;
    return count;
  }

  List<ShopModel> apply(List<ShopModel> shops, String search) {
    final query = search.trim().toLowerCase();
    List<ShopModel> results = [];

    // Skip shops that do not match the selected filters.
    for (int i = 0; i < shops.length; i++) {
      final shop = shops[i];
      final matchesSearch = shop.name.toLowerCase().contains(query) ||
          shop.address.toLowerCase().contains(query);
      final price = shop.startingPrice;
      final slot = shop.nextSlot?.trim() ?? '';
      if (!matchesSearch) continue;
      if (maxPrice != null && (price == null || price > maxPrice!)) continue;
      if (shop.rating < minRating) continue;
      if (crowdLevel != null &&
          shop.crowdLevel?.trim().toLowerCase() != crowdLevel!.trim().toLowerCase()) {
        continue;
      }
      if (hasNextSlot && slot.isEmpty) continue;
      if (favouritesOnly && !shop.isFavourite) continue;
      results.add(shop);
    }

    // Preserve the original order when shops have equal sort values.
    int originalOrder(ShopModel a, ShopModel b) =>
        shops.indexOf(a).compareTo(shops.indexOf(b));

    switch (sort) {
      case ShopSort.recommended:
        break;
      case ShopSort.highestRated:
        results.sort((a, b) {
          final order = b.rating.compareTo(a.rating);
          return order == 0 ? originalOrder(a, b) : order;
        });
        break;
      case ShopSort.lowestPrice:
        results.sort((a, b) {
          final aPrice = a.startingPrice;
          final bPrice = b.startingPrice;
          // Unknown prices should appear last, not as zero.
          if (aPrice == null && bPrice == null) return originalOrder(a, b);
          if (aPrice == null) return 1;
          if (bPrice == null) return -1;
          final order = aPrice.compareTo(bPrice);
          return order == 0 ? originalOrder(a, b) : order;
        });
        break;
      case ShopSort.mostReviewed:
        results.sort((a, b) {
          final order = b.reviewCount.compareTo(a.reviewCount);
          return order == 0 ? originalOrder(a, b) : order;
        });
        break;
    }
    return results;
  }
}

// Reusable bottom sheet. Changes only take effect after tapping Show shops.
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
  State<ShopFilterSheet> createState() => _ShopFilterSheetState();
}

class _ShopFilterSheetState extends State<ShopFilterSheet> {
  late ShopSort sort;
  late int? maxPrice;
  late double minRating;
  late String? crowdLevel;
  late bool hasNextSlot;
  late bool favouritesOnly;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialFilters;
    sort = initial.sort;
    maxPrice = initial.maxPrice;
    minRating = initial.minRating;
    crowdLevel = initial.crowdLevel;
    hasNextSlot = initial.hasNextSlot;
    favouritesOnly = initial.favouritesOnly;
  }

  ShopFilters get selectedFilters => ShopFilters(
    sort: sort,
    maxPrice: maxPrice,
    minRating: minRating,
    crowdLevel: crowdLevel,
    hasNextSlot: hasNextSlot,
    favouritesOnly: favouritesOnly,
  );

  // Read price and crowd options from the shop list instead of hardcoding them.
  int get highestPrice {
    int highest = maxPrice ?? 0;
    for (final shop in widget.shops) {
      final price = shop.startingPrice;
      if (price != null && price > highest) highest = price;
    }
    return highest;
  }

  List<String> get crowdOptions {
    final options = <String, String>{};
    for (final shop in widget.shops) {
      final level = shop.crowdLevel?.trim();
      if (level != null && level.isNotEmpty) {
        final key = level.toLowerCase();
        if (!options.containsKey(key)) {
          options[key] = level;
        }
      }
    }
    if (crowdLevel != null) {
      final key = crowdLevel!.toLowerCase();
      if (!options.containsKey(key)) {
        options[key] = crowdLevel!;
      }
    }
    final levels = options.values.toList();
    levels.sort();
    return levels;
  }

  void resetFilters() {
    setState(() {
      sort = ShopSort.recommended;
      maxPrice = null;
      minRating = 0;
      crowdLevel = null;
      hasNextSlot = false;
      favouritesOnly = false;
    });
  }

  Widget sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: AppColors.text,
      ),
    );
  }

  Widget optionChip(String label, bool selected, VoidCallback onTap) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.primary.withValues(alpha: 0.09),
      side: BorderSide(
        color: selected ? AppColors.primary : AppColors.border,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      labelStyle: TextStyle(
        fontSize: 13,
        color: selected ? AppColors.primary : AppColors.text,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
      ),
    );
  }

  Widget priceFilter() {
    final hasPrices = widget.shops.any((shop) => shop.startingPrice != null);
    // The last slider position means no price limit, including unknown prices.
    final upper = highestPrice + 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: sectionTitle('Maximum starting price')),
            Text(
              maxPrice == null ? 'Any price' : formatRupees(maxPrice!),
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ],
        ),
        if (hasPrices || maxPrice != null) ...[
          Slider(
            min: 0,
            max: upper.toDouble(),
            divisions: upper <= 100 ? upper : null,
            value: (maxPrice ?? upper).toDouble(),
            activeColor: AppColors.primary,
            inactiveColor: AppColors.border,
            label: maxPrice == null ? 'Any price' : formatRupees(maxPrice!),
            onChanged: (value) {
              final amount = value.round();
              setState(() => maxPrice = amount >= upper ? null : amount);
            },
          ),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Rs. 0', style: TextStyle(fontSize: 12, color: AppColors.secondary)),
              Text('Any price', style: TextStyle(fontSize: 12, color: AppColors.secondary)),
            ],
          ),
        ] else
          const Padding(
            padding: EdgeInsets.only(top: 10),
            child: Text('No starting prices listed yet.',
                style: TextStyle(fontSize: 12, color: AppColors.secondary)),
          ),
      ],
    );
  }

  Widget checkOption(String title, String subtitle, bool value,
      ValueChanged<bool> onChanged) {
    return CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      activeColor: AppColors.primary,
      value: value,
      onChanged: (checked) => onChanged(checked ?? false),
      title: Text(title, style: const TextStyle(fontSize: 14, color: AppColors.text)),
      subtitle: Text(subtitle,
          style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
      controlAffinity: ListTileControlAffinity.trailing,
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = selectedFilters.apply(widget.shops, widget.searchQuery).length;
    final options = crowdOptions;

    return SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.86,
        ),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Filters', style: TextStyle(
                          fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.text,
                        )),
                        SizedBox(height: 4),
                        Text('Find the right shop for you.', style: TextStyle(
                          fontSize: 13, color: AppColors.secondary,
                        )),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: resetFilters,
                    style: TextButton.styleFrom(foregroundColor: AppColors.primary),
                    child: const Text('Reset'),
                  ),
                  IconButton(
                    tooltip: 'Close filters',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: AppColors.text),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    sectionTitle('Sort by'),
                    const SizedBox(height: 10),
                    Wrap(spacing: 8, runSpacing: 4, children: [
                      optionChip('Recommended', sort == ShopSort.recommended,
                              () => setState(() => sort = ShopSort.recommended)),
                      optionChip('Highest rated', sort == ShopSort.highestRated,
                              () => setState(() => sort = ShopSort.highestRated)),
                      optionChip('Price: low to high', sort == ShopSort.lowestPrice,
                              () => setState(() => sort = ShopSort.lowestPrice)),
                      optionChip('Most reviewed', sort == ShopSort.mostReviewed,
                              () => setState(() => sort = ShopSort.mostReviewed)),
                    ]),
                    const SizedBox(height: 24),
                    priceFilter(),
                    const SizedBox(height: 24),
                    sectionTitle('Minimum rating'),
                    const SizedBox(height: 10),
                    Wrap(spacing: 8, runSpacing: 4, children: [
                      for (final rating in [0.0, 3.0, 4.0, 4.5, 4.8])
                        optionChip(rating == 0 ? 'Any' : '${rating.toStringAsFixed(1)}+',
                            minRating == rating,
                                () => setState(() => minRating = rating)),
                    ]),
                    const SizedBox(height: 24),
                    sectionTitle('Crowd level'),
                    const SizedBox(height: 10),
                    Wrap(spacing: 8, runSpacing: 4, children: [
                      optionChip('Any', crowdLevel == null,
                              () => setState(() => crowdLevel = null)),
                      for (final level in options)
                        optionChip(level, crowdLevel?.toLowerCase() == level.toLowerCase(),
                                () => setState(() => crowdLevel = level)),
                    ]),
                    if (options.isEmpty)
                      const Text('No crowd information listed yet.',
                          style: TextStyle(fontSize: 12, color: AppColors.secondary)),
                    const SizedBox(height: 24),
                    sectionTitle('More options'),
                    const SizedBox(height: 4),
                    checkOption('Has a listed next slot', 'Only shops showing a next slot',
                        hasNextSlot, (value) => setState(() => hasNextSlot = value)),
                    const Divider(height: 1, color: AppColors.border),
                    checkOption('Favourites only', 'Only shops you have saved',
                        favouritesOnly, (value) => setState(() => favouritesOnly = value)),
                  ],
                ),
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context, selectedFilters),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text('Show $count ${count == 1 ? 'shop' : 'shops'}',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}