// Lets the customer change sorting, budget, rating, and service filters.
import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../constants/shared/app_colors.dart';
import '../../../constants/shared/service_catalog.dart';
import '../../../model/customer/discover/customer_shop_filters.dart';
import '../../../model/shared/shop_model.dart';

// Existing callers can still import the filter sheet.
export '../../../model/customer/discover/customer_shop_filters.dart';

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
  late List<String> serviceIds;
  final budgetController = TextEditingController();
  late bool favouritesOnly;
  late double? minimumRating;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialFilters;
    sort = initial.sort;
    serviceIds = List.of(initial.serviceIds);
    budgetController.text = initial.maxPrice?.toString() ?? '';
    favouritesOnly = initial.favouritesOnly;
    minimumRating = initial.minimumRating;
  }

  @override
  void dispose() {
    // Release the controllers and listeners when this object is disposed.
    budgetController.dispose();
    super.dispose();
  }

  int? get maxPrice => int.tryParse(budgetController.text.trim(), radix: 10);

  bool get invalidBudget {
    final amount = maxPrice;
    return budgetController.text.trim().isNotEmpty &&
        (amount == null || amount < 0);
  }

  // Reuse ShopFilters from customer_shop_filters.dart.
  ShopFilters get selectedFilters => ShopFilters(
    sort: sort,
    serviceIds: List.of(serviceIds),
    maxPrice: maxPrice,
    favouritesOnly: favouritesOnly,
    minimumRating: minimumRating,
  );

  // Resets the filter choices to their default values.
  void resetFilters() {
    setState(() {
      sort = ShopSort.recommended;
      serviceIds = [];
      budgetController.clear();
      favouritesOnly = false;
      minimumRating = null;
    });
  }

  // The budget refers to the combined price if services are selected.
  int get budgetUpper {
    int highest = 0;
    for (final shop in widget.shops) {
      final price = selectedFilters.priceFor(shop);
      if (price != null && price > highest) highest = price;
    }
    return ((highest + 49) ~/ 50 + 1) * 50;
  }

  // Keep the same names and menu grouping as the barber's Services tab.
  Widget serviceGroup(String title, List<String> ids) {
    final services = serviceCatalog.where((s) => ids.contains(s.id)).toList();
    if (services.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 12,
              fontWeight: FontWeight.w600, color: AppColors.secondary)),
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
                  backgroundColor: Colors.white.withValues(alpha: 0.72),
                  selectedColor: AppColors.avatar.withValues(alpha: 0.85),
                  side: BorderSide(color: serviceIds.contains(service.id)
                      ? AppColors.primary.withValues(alpha: 0.4) : AppColors.border),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  labelStyle: TextStyle(fontSize: 12,
                      color: serviceIds.contains(service.id) ? AppColors.primary : AppColors.text),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // Reuses the section heading style.
  Widget sectionTitle(IconData icon, String title) {
    return Row(children: [
      Icon(icon, size: 17, color: AppColors.primary),
      const SizedBox(width: 8),
      Expanded(child: Text(title, style: const TextStyle(
        fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.text,
      ))),
    ]);
  }

  // Shares the same panel style between filter sections.
  Widget sectionCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: Colors.white.withValues(alpha: 0.9)),
      ),
      child: child,
    );
  }

  // Displays one sorting option and its selected state.
  Widget sortChip(String label, ShopSort value) {
    final selected = sort == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => sort = value),
      showCheckmark: false,
      backgroundColor: Colors.white.withValues(alpha: 0.7),
      selectedColor: AppColors.avatar,
      side: BorderSide(color: selected ? AppColors.primary.withValues(alpha: 0.4) : AppColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      labelStyle: TextStyle(fontSize: 12,
          color: selected ? AppColors.primary : AppColors.secondary,
          fontWeight: FontWeight.w600),
    );
  }

  // Displays the budget input and range options.
  Widget budgetCard() {
    final upper = budgetUpper;
    final label = invalidBudget || maxPrice == null
        ? 'Any price' : formatRupees(maxPrice!);
    return sectionCard(child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Expanded(child: sectionTitle(Icons.payments_outlined, 'Budget')),
          const SizedBox(width: 8),
          SizedBox(
            width: 120,
            child: TextField(
              controller: budgetController,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontSize: 12, color: AppColors.text),
              decoration: InputDecoration(
                isDense: true,
                hintText: 'No limit',
                hintStyle: const TextStyle(fontSize: 11),
                prefixText: 'Rs. ',
                prefixStyle: const TextStyle(fontSize: 12),
                contentPadding: const EdgeInsets.symmetric(horizontal: 9, vertical: 9),
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                suffixIcon: budgetController.text.isEmpty ? null : IconButton(
                  tooltip: 'Clear budget',
                  onPressed: () => setState(budgetController.clear),
                  icon: const Icon(Icons.close, size: 16),
                  constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                  padding: EdgeInsets.zero,
                ),
                suffixIconConstraints: const BoxConstraints(minWidth: 28, minHeight: 28),
              ),
            ),
          ),
        ]),
        const SizedBox(height: 6),
        Text(serviceIds.isEmpty
            ? 'Based on the price displayed on each shop card.'
            : 'Combined price of selected services at each salon.',
            style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
        if (invalidBudget)
          const Text('Enter a valid whole amount.',
              style: TextStyle(fontSize: 11, color: AppColors.danger)),
        Slider(
          min: 0,
          max: upper.toDouble(),
          divisions: upper ~/ 50,
          value: (invalidBudget ? upper : (maxPrice ?? upper))
              .clamp(0, upper).toDouble(),
          label: label,
          activeColor: AppColors.primary,
          inactiveColor: AppColors.avatar,
          onChanged: (value) => setState(() {
            final amount = value.round();
            budgetController.text = amount >= upper ? '' : amount.toString();
          }),
        ),
        const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('Rs. 0', style: TextStyle(fontSize: 11, color: AppColors.secondary)),
          Text('No limit', style: TextStyle(fontSize: 11, color: AppColors.secondary)),
        ]),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    final count = selectedFilters.apply(widget.shops, widget.searchQuery).length;
    final radius = BorderRadius.circular(26);
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          10, 0, 10, 8 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: Container(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.86),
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
                border: Border.all(color: Colors.white.withValues(alpha: 0.9)),
              ),
              child: LayoutBuilder(builder: (context, constraints) {
                final header = <Widget>[
                  const SizedBox(height: 10),
                  Container(width: 34, height: 4, decoration: BoxDecoration(
                      color: AppColors.disabled, borderRadius: BorderRadius.circular(4))),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 12, 10),
                    child: Row(children: [
                      Container(width: 40, height: 40, decoration: BoxDecoration(
                          color: AppColors.avatar, borderRadius: BorderRadius.circular(13)),
                          child: const Icon(Icons.tune_rounded, color: AppColors.primary, size: 22)),
                      const SizedBox(width: 10),
                      const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Filters', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700, color: AppColors.text)),
                        Text('Find the right barber', style: TextStyle(fontSize: 12, color: AppColors.secondary)),
                      ])),
                      TextButton(onPressed: resetFilters, style: TextButton.styleFrom(
                          foregroundColor: AppColors.primary), child: const Text('Reset')),
                    ]),
                  ),
                ];
                final content = Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    sectionCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      sectionTitle(Icons.sort_rounded, 'Sort by'),
                      const SizedBox(height: 8),
                      Wrap(spacing: 8, runSpacing: 4, children: [
                        sortChip('Recommended', ShopSort.recommended),
                        sortChip('Nearby', ShopSort.nearby),
                        sortChip('Price: low to high', ShopSort.lowestPrice),
                        sortChip('Highest rated', ShopSort.highestRated),
                        sortChip('Most reviewed', ShopSort.mostReviewed),
                      ]),
                      const Text('Nearby uses your selected location. Ratings are from verified reviews.',
                          style: TextStyle(fontSize: 11, color: AppColors.secondary)),
                    ])),
                    const SizedBox(height: 10),
                    sectionCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      sectionTitle(Icons.star_outline_rounded, 'Minimum rating'),
                      const SizedBox(height: 8),
                      Wrap(spacing: 8, children: [
                        ChoiceChip(label: const Text('Any'), selected: minimumRating == null,
                            onSelected: (_) => setState(() => minimumRating = null)),
                        for (final value in [3.0, 4.0, 4.5])
                          ChoiceChip(label: Text('$value+ stars'), selected: minimumRating == value,
                              onSelected: (_) => setState(() => minimumRating = value)),
                      ]),
                      const SizedBox(height: 10),
                      sectionTitle(Icons.content_cut_rounded, 'Services'),
                      const SizedBox(height: 6),
                      const Text('Show barbers offering all selected services.',
                          style: TextStyle(fontSize: 12, color: AppColors.secondary)),
                      serviceGroup('Hair', ['haircut', 'styling', 'colouring', 'hair_wash']),
                      serviceGroup('Beard & shave', ['beard', 'shaving']),
                      serviceGroup('Face care', ['facial_wash', 'facial_treatment']),
                      serviceGroup('More', [for (final s in serviceCatalog)
                        if (!['haircut', 'styling', 'colouring', 'hair_wash', 'beard', 'shaving', 'facial_wash', 'facial_treatment'].contains(s.id)) s.id]),
                    ])),
                    const SizedBox(height: 10),
                    budgetCard(),
                    const SizedBox(height: 10),
                    sectionCard(child: SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: const Icon(Icons.favorite_border_rounded, color: AppColors.primary, size: 21),
                      title: const Text('Favourites only', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.text)),
                      subtitle: const Text('Show your saved shops', style: TextStyle(fontSize: 12, color: AppColors.secondary)),
                      value: favouritesOnly,
                      activeThumbColor: AppColors.primary,
                      onChanged: (value) => setState(() => favouritesOnly = value),
                    )),

                  ]),
                );
                final footer = Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
                  child: SizedBox(width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(minimumSize: const Size(0, 48),
                          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
                      onPressed: invalidBudget ? null : () => Navigator.pop(context, selectedFilters),
                      child: Text(selectedFilters.needsRatings ? 'Apply filters' : 'Show $count ${count == 1 ? 'shop' : 'shops'}',
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    ),
                  ),
                );
                // On short screens let the heading and action scroll too.
                if (constraints.maxHeight < 360 ||
                    MediaQuery.textScalerOf(context).scale(14) > 20) {
                  return SingleChildScrollView(child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [...header, content, footer],
                  ));
                }
                return Column(mainAxisSize: MainAxisSize.min, children: [
                  ...header,
                  Flexible(child: SingleChildScrollView(child: content)),
                  footer,
                ]);
              }),
            ),
          ),
        ),
      ),
    );
  }
}