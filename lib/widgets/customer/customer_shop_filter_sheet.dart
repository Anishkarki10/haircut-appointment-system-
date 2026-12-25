import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import '../../constants/shared/app_colors.dart';
import '../../constants/shared/service_catalog.dart';
import '../../model/customer/discover/customer_shop_filters.dart';
import '../../model/shared/shop_model.dart';
import '../../utils/customer/customer_location.dart';

// Existing callers can still import the filter sheet.
export '../../model/customer/discover/customer_shop_filters.dart';

// Return the filters and distance together when Apply is pressed.
class ShopFilterResult {
  const ShopFilterResult({required this.filters, required this.radius});

  final ShopFilters filters;
  final double radius;
}

class ShopFilterSheet extends StatefulWidget {
  const ShopFilterSheet({
    super.key,
    required this.shops,
    required this.searchQuery,
    required this.initialFilters,
    required this.currentLocation,
    required this.initialRadius,
  });

  final List<ShopModel> shops;
  final String searchQuery;
  final ShopFilters initialFilters;
  final LatLng? currentLocation;
  final double initialRadius;

  @override
  State<ShopFilterSheet> createState() => _ShopFilterSheetState();
}

class _ShopFilterSheetState extends State<ShopFilterSheet> {
  late ShopSort sort;
  late List<String> serviceIds;
  final budgetController = TextEditingController();
  late double radius;
  late bool favouritesOnly;
  late double? minimumRating;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialFilters;
    sort = initial.sort;
    serviceIds = List.of(initial.serviceIds);
    budgetController.text = initial.maxPrice?.toString() ?? '';
    radius = widget.initialRadius;
    favouritesOnly = initial.favouritesOnly;
    minimumRating = initial.minimumRating;
  }

  @override
  void dispose() {
    budgetController.dispose();
    super.dispose();
  }

  int? get maxPrice => int.tryParse(budgetController.text.trim(), radix: 10);

  bool get invalidBudget {
    final amount = maxPrice;
    return budgetController.text.trim().isNotEmpty &&
        (amount == null || amount < 0);
  }

  // Match the same distance behaviour as the Discover header.
  String get searchQuery =>
      radius == widget.initialRadius ? widget.searchQuery : '';

  List<ShopModel> get nearbyShops {
    if (radius == 0 || widget.currentLocation == null) return widget.shops;
    return widget.shops.where((shop) {
      final km = shopDistanceKm(widget.currentLocation, shop);
      return km != null && km <= radius;
    }).toList();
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
      budgetController.clear();
      radius = widget.searchQuery.trim().isEmpty ? nearbyRadiusKm : 0;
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

  Widget sectionTitle(IconData icon, String title) {
    return Row(children: [
      Icon(icon, size: 17, color: AppColors.primary),
      const SizedBox(width: 8),
      Expanded(child: Text(title, style: const TextStyle(
        fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.text,
      ))),
    ]);
  }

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

  // Sort and distance use the same chip design.
  Widget filterChip(String label, bool selected, VoidCallback onTap) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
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

  Widget sortChip(String label, ShopSort value) {
    return filterChip(label, sort == value, () => setState(() => sort = value));
  }

  Widget distanceCard() {
    final options = <double>{
      2, 5, 10, 20,
      if (widget.initialRadius > 0) widget.initialRadius,
      0,
    };
    return sectionCard(child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle(Icons.location_on_outlined, 'Nearby distance'),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 4, children: [
          for (final km in options)
            filterChip(
              km == 0 ? 'All shops' : '${km == km.roundToDouble() ? km.toInt() : km} km',
              radius == km,
                  () => setState(() => radius = km),
            ),
        ]),
        if (widget.searchQuery.trim().isNotEmpty)
          const Text('Selecting a distance switches to nearby browsing.',
              style: TextStyle(fontSize: 12, color: AppColors.secondary)),
        if (widget.currentLocation == null && radius > 0)
          const Text('Set your location on Discover to filter by distance.',
              style: TextStyle(fontSize: 12, color: AppColors.secondary)),
      ],
    ));
  }

  Widget budgetCard() {
    final upper = budgetUpper;
    final label = invalidBudget || maxPrice == null
        ? 'Any price' : formatRupees(maxPrice!);
    return sectionCard(child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle(Icons.payments_outlined, 'Budget'),
        const SizedBox(height: 6),
        Text(serviceIds.isEmpty
            ? 'Based on the price displayed on each shop card.'
            : 'Combined price of selected services at each salon.',
            style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
        const SizedBox(height: 10),
        TextField(
          controller: budgetController,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: 'Maximum budget',
            prefixText: 'Rs. ',
            hintText: 'No limit',
            errorText: invalidBudget ? 'Enter a valid whole amount' : null,
            filled: true,
            fillColor: AppColors.surface,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            suffixIcon: budgetController.text.isEmpty ? null : IconButton(
              tooltip: 'Clear budget',
              icon: const Icon(Icons.close),
              onPressed: () => setState(budgetController.clear),
            ),
          ),
        ),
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
    final count = selectedFilters.apply(nearbyShops, searchQuery).length;
    final needsLocation = widget.currentLocation == null && radius > 0;
    final sheetRadius = BorderRadius.circular(26);
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          10, 0, 10, 8 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: ClipRRect(
          borderRadius: sheetRadius,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: Container(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.86),
              decoration: BoxDecoration(
                borderRadius: sheetRadius,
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
                    distanceCard(),
                    const SizedBox(height: 10),
                    sectionCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      sectionTitle(Icons.sort_rounded, 'Sort by'),
                      const SizedBox(height: 8),
                      Wrap(spacing: 8, runSpacing: 4, children: [
                        sortChip('Recommended', ShopSort.recommended),
                        sortChip('Price: low to high', ShopSort.lowestPrice),
                        sortChip('Highest rated', ShopSort.highestRated),
                        sortChip('Most reviewed', ShopSort.mostReviewed),
                      ]),
                      const Text('Recommended keeps nearby shops first when location is available. Ratings are from verified reviews.',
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
                      onPressed: invalidBudget ? null : () => Navigator.pop(
                        context, ShopFilterResult(filters: selectedFilters, radius: radius),
                      ),
                      child: Text(selectedFilters.needsRatings || needsLocation
                          ? 'Apply filters' : 'Show $count ${count == 1 ? 'shop' : 'shops'}',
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