// Customer · Discover · Shop filters.
// Keep changes here until the customer applies them to Discover.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../constants/app_colors.dart';
import '../../../constants/service_catalog.dart';
import '../../../model/customer_shop_filters.dart';
import '../../../model/shop_model.dart';
import '../../shared/primary_button.dart';
import 'customer_discover_service_sheet.dart';

export '../../../model/customer_shop_filters.dart';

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
  // US49: Use the same sort options as the shop list.
  static const sortNames = {
    ShopSort.recommended: 'Recommended',
    ShopSort.nearby: 'Nearby',
    ShopSort.lowestPrice: 'Lowest price',
    ShopSort.highestRated: 'Highest rated',
    ShopSort.mostReviewed: 'Most reviewed',
  };

  late ShopSort sort;
  late List<String> serviceIds;
  late bool favouritesOnly;
  double? rating;
  int? budget;
  static const int sliderMax = 5000;

  @override
  void initState() {
    super.initState();
    loadFilters(widget.initialFilters);
  }

  void loadFilters(ShopFilters filters) {
    sort = filters.sort;
    serviceIds = List.of(filters.serviceIds);
    favouritesOnly = filters.favouritesOnly;
    rating = filters.minimumRating;
    budget = filters.maxPrice;
  }

  // Use the existing ShopFilters rules for both the preview and the final list.
  ShopFilters get filters => ShopFilters(
    sort: sort,
    serviceIds: List.of(serviceIds),
    favouritesOnly: favouritesOnly,
    minimumRating: rating,
    maxPrice: budget,
  );

  // Reuse the All services picker without applying its choices to Discover yet.
  Future<void> chooseServices() async {
    final ids = await CustomerServiceSheet.show(
      context,
      shops: widget.shops.where((shop) => shop.acceptingClients).toList(),
      initialIds: serviceIds,
    );
    if (!mounted || ids == null) return;
    setState(() {
      serviceIds = ids;
    });
  }

  // The keyboard opens only when the customer wants an exact amount.
  Future<void> enterBudget() async {
    final key = GlobalKey<FormState>();
    var amount = budget?.toString() ?? '';
    final result = await showDialog<int>(
      context: context,
      builder: (dialog) {
        void confirm() {
          if (key.currentState!.validate()) {
            Navigator.pop(dialog, int.parse(amount));
          }
        }

        return AlertDialog(
          backgroundColor: AppColors.surface,
          scrollable: true,
          title: const Text('Maximum budget'),
          content: Form(
            key: key,
            child: TextFormField(
              initialValue: amount,
              autofocus: true,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              inputFormatters: [
                TextInputFormatter.withFunction((oldValue, newValue) {
                  return RegExp(r'^[0-9]*$').hasMatch(newValue.text)
                      ? newValue : oldValue;
                }),
              ],
              decoration: const InputDecoration(
                prefixText: 'Rs. ',
                counterText: '',
                hintText: '500',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (int.tryParse(value ?? '') == null) {
                  return 'Enter a whole amount in rupees.';
                }
                return null;
              },
              onChanged: (value) => amount = value,
              onFieldSubmitted: (_) => confirm(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Cancel'),
            ),
            FilledButton(onPressed: confirm, child: const Text('Set budget')),
          ],
        );
      },
    );
    if (!mounted || result == null) return;
    setState(() {
      budget = result;
    });
  }

  Widget heading(String label) => Text(label, style: TextStyle(
    fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.text,
  ));

  Widget note(String label) => Text(label, style: TextStyle(
    fontSize: 12, height: 1.4, color: AppColors.secondary,
  ));

  // Keep the amount and slider in sync. Only No limit clears the price cap.
  Widget budgetPanel() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.selected,
        borderRadius: BorderRadius.circular(20),
      ),
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: heading('Budget')),
          TextButton(
            onPressed: () => setState(() {
              budget = null;
            }),
            style: TextButton.styleFrom(foregroundColor: AppColors.primary),
            child: Text(budget == null ? 'No limit ✓' : 'No limit'),
          ),
        ]),
        Semantics(
          button: true,
          label: 'Edit maximum budget',
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: enterBudget,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(children: [
                Expanded(child: Text(
                  budget == null ? 'Any price' : formatRupees(budget!),
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700,
                      color: AppColors.primary),
                )),
                CircleAvatar(
                  radius: 17, backgroundColor: AppColors.surface,
                  child: Icon(Icons.edit_outlined, color: AppColors.primary, size: 18),
                ),
              ]),
            ),
          ),
        ),
        note(serviceIds.isEmpty
            ? 'Maximum price shown on the shop card.'
            : 'Maximum total for all selected services.'),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 5,
            activeTrackColor: AppColors.primary,
            inactiveTrackColor: AppColors.primary.withValues(alpha: 0.16),
            thumbColor: AppColors.primary,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
            overlayColor: AppColors.primary.withValues(alpha: 0.10),
          ),
          child: Slider(
            max: sliderMax.toDouble(),
            // Keep larger typed budgets intact and limit only the thumb position.
            value: (budget ?? sliderMax).clamp(0, sliderMax).toDouble(),
            semanticFormatterCallback: (value) => formatRupees(value.round()),
            onChanged: (value) => setState(() => budget = value.round()),
            onChangeEnd: (value) {
              // Snap to Rs. 50 on release. Typed amounts stay exact.
              setState(() => budget = (value / 50).round() * 50);
            },
          ),
        ),
        SizedBox(
          width: double.infinity,
          child: Wrap(alignment: WrapAlignment.spaceBetween, spacing: 10, children: [
            note('Rs. 0'),
            note(formatRupees(sliderMax)),
          ]),
        ),
      ]),
    );
  }

  Widget ratingOption(double? value) {
    final selected = rating == value;
    return ChoiceChip(
      selected: selected,
      showCheckmark: false,
      selectedColor: AppColors.primary,
      backgroundColor: AppColors.surface,
      side: BorderSide(color: selected ? AppColors.primary : AppColors.border),
      shape: const StadiumBorder(),
      label: Text(value == null ? 'Any' : '★ $value+',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
              color: selected ? AppColors.onPrimary : AppColors.text)),
      onSelected: (_) => setState(() => rating = value),
    );
  }

  Widget options() {
    final names = serviceCatalog
        .where((item) => serviceIds.contains(item.id))
        .map((item) => item.name);
    final divider = Divider(height: 20, color: AppColors.border);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          heading('Sort by'),
          const SizedBox(width: 16),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<ShopSort>(
                value: sort,
                isExpanded: true,
                alignment: AlignmentDirectional.centerEnd,
                dropdownColor: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                icon: Icon(Icons.expand_more, color: AppColors.primary),
                items: [
                  for (final entry in sortNames.entries)
                    DropdownMenuItem(
                      value: entry.key,
                      child: Text(entry.value, overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600,
                              color: AppColors.primary)),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => sort = value);
                  }
                },
              ),
            ),
          ),
        ]),
        divider,
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: heading('Services'),
          subtitle: note(names.isEmpty ? 'All services' : names.join(' · ')),
          trailing: Icon(Icons.chevron_right_rounded, color: AppColors.primary),
          onTap: chooseServices,
        ),
        const SizedBox(height: 12),
        budgetPanel(),
        const SizedBox(height: 20),
        heading('Minimum rating'),
        const SizedBox(height: 6),
        Wrap(spacing: 6, children: [
          ratingOption(null),
          for (final value in [3.0, 4.0, 4.5]) ratingOption(value),
        ]),
        divider,
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          secondary: Icon(favouritesOnly ? Icons.favorite : Icons.favorite_border,
              size: 21, color: AppColors.primary),
          title: heading('Favourites only'),
          value: favouritesOnly,
          activeThumbColor: AppColors.onPrimary,
          activeTrackColor: AppColors.primary,
          onChanged: (value) => setState(() => favouritesOnly = value),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selection = filters;
    // Ratings load in Discover. Avoid an incorrect count before they arrive.
    var label = 'Apply filters';
    if (!selection.needsRatings) {
      final count = selection.apply(widget.shops, widget.searchQuery).length;
      label = count == 0 ? 'Show results (0)' : 'Show $count ${count == 1 ? 'shop' : 'shops'}';
    }

    final header = Padding(
      padding: const EdgeInsets.fromLTRB(8, 10, 12, 4),
      child: Column(children: [
        Container(width: 36, height: 4, decoration: BoxDecoration(
          color: AppColors.border, borderRadius: BorderRadius.circular(4),
        )),
        const SizedBox(height: 6),
        Row(children: [
          IconButton(
            tooltip: 'Close filters',
            icon: const Icon(Icons.close_rounded),
            onPressed: () => Navigator.pop(context),
          ),
          Expanded(child: Text('Filters', style: TextStyle(
            fontSize: 21, fontWeight: FontWeight.w700, color: AppColors.text,
          ))),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.primary),
            onPressed: () => setState(() => loadFilters(const ShopFilters())),
            child: const Text('Reset'),
          ),
        ]),
      ]),
    );
    final footer = Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
      child: PrimaryButton(
        label: label,
        onPressed: () => Navigator.pop(context, selection),
      ),
    );

    return Material(
      color: AppColors.background,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.88),
          child: LayoutBuilder(builder: (context, constraints) {
            // Keep Apply accessible in landscape and with large system text.
            if (constraints.maxHeight < 340 ||
                MediaQuery.textScalerOf(context).scale(14) > 20) {
              return SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min,
                    children: [header, options(), footer]),
              );
            }
            return Column(mainAxisSize: MainAxisSize.min, children: [
              header,
              Divider(height: 1, color: AppColors.border),
              Flexible(child: SingleChildScrollView(child: options())),
              Divider(height: 1, color: AppColors.border),
              footer,
            ]);
          }),
        ),
      ),
    );
  }
}