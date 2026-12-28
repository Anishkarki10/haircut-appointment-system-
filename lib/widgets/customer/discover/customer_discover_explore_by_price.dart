// Displays service starting prices and opens the corresponding filter.
import 'package:flutter/material.dart';

import '../../../constants/customer/discover/customer_discover_style.dart';
import '../../../constants/shared/app_colors.dart';
import '../../../constants/shared/service_catalog.dart';
import '../../../model/shared/shop_model.dart';
import '../../../utils/customer/discover/customer_discover_service_utils.dart';

import 'customer_discover_widgets.dart';

class CustomerDiscoverExploreByPrice extends StatelessWidget {
  const CustomerDiscoverExploreByPrice({
    super.key,
    required this.shops,
    required this.onSelect,
    required this.onViewAll,
  });

  final List<ShopModel> shops;
  final ValueChanged<String> onSelect;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    final entries = discoverStartingPrices(shops).entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    return Column(children: [
      if (entries.isNotEmpty) ...[
        // Reuse DiscoverHeading from customer_discover_widgets.dart.
        DiscoverHeading(
          'Explore by price',
          action: TextButton(onPressed: onViewAll, child: const Text('View all')),
        ),
        LayoutBuilder(builder: (context, constraints) {
          final compact = constraints.maxWidth < 310 ||
              MediaQuery.textScalerOf(context).scale(14) > 18;
          final width = compact || entries.length == 1
              ? constraints.maxWidth : (constraints.maxWidth - 10) / 2;
          return Wrap(spacing: 10, runSpacing: 10, children: [
            for (var i = 0; i < entries.length && i < 4; i++)
              SizedBox(
                width: entries.length == 3 && i == 2 ? constraints.maxWidth : width,
                child: _PriceTile(
                  service: entries[i].key,
                  amount: entries[i].value,
                  index: i,
                  onTap: () => onSelect(entries[i].key.id),
                ),
              ),
          ]);
        }),
        const SizedBox(height: 8),
      ],
    ]);
  }
}

class _PriceTile extends StatelessWidget {
  const _PriceTile({
    required this.service,
    required this.amount,
    required this.index,
    required this.onTap,
  });

  final CatalogService service;
  final int amount;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = index == 0;
    final ink = dark ? Colors.white : AppColors.primary;
    return Material(
      color: CustomerDiscoverStyle.priceColors[index],
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(children: [
          Positioned(
            right: -24, bottom: -34,
            child: IgnorePointer(child: Icon(
              discoverServiceIcon(service), size: 108, color: ink.withAlpha(16),
            )),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                CircleAvatar(
                  radius: 17,
                  backgroundColor: dark ? Colors.white24 : Colors.white70,
                  child: Icon(discoverServiceIcon(service), color: ink, size: 18),
                ),
                const Spacer(),
                Icon(Icons.north_east_rounded, size: 17, color: ink),
              ]),
              const SizedBox(height: 10),
              ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: MediaQuery.textScalerOf(context).scale(14) * 2.4,
                ),
                child: Text(service.name, style: TextStyle(
                  color: ink, fontWeight: FontWeight.w600, height: 1.2, fontSize: 14,
                )),
              ),
              const SizedBox(height: 6),
              Text('From ${formatRupees(amount)}',
                  style: TextStyle(color: ink, fontSize: 14, fontWeight: FontWeight.w800)),
            ]),
          ),
        ]),
      ),
    );
  }
}