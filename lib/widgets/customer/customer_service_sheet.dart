import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../constants/shared/app_colors.dart';
import '../../constants/shared/service_catalog.dart';
import '../../model/shared/shop_model.dart';

// Use the same published services and prices as the shop filters.
Map<CatalogService, int> _startingPrices(List<ShopModel> shops) {
  final prices = <CatalogService, int>{};
  for (final service in serviceCatalog) {
    for (final shop in shops) {
      if (!shop.services.contains(service.id)) continue;
      final price = shop.priceOf(service);
      final lowest = prices[service];
      if (lowest == null || price < lowest) prices[service] = price;
    }
  }
  return prices;
}

class CustomerServiceSheet extends StatefulWidget {
  const CustomerServiceSheet({
    super.key,
    required this.shops,
    required this.initialIds,
  });

  final List<ShopModel> shops;
  final List<String> initialIds;

  static Future<List<String>?> show(
      BuildContext context, {
        required List<ShopModel> shops,
        required List<String> initialIds,
      }) {
    return showModalBottomSheet<List<String>>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CustomerServiceSheet(shops: shops, initialIds: initialIds),
    );
  }

  @override
  State<CustomerServiceSheet> createState() => _CustomerServiceSheetState();
}

class _CustomerServiceSheetState extends State<CustomerServiceSheet> {
  late final selected = widget.initialIds.toSet();
  late final prices = _startingPrices(widget.shops);

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      heightFactor: 0.78,
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xF5FFFFFF), Color(0xEDE6F5EE)],
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              border: Border.fromBorderSide(BorderSide(color: Colors.white70)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                child: Column(children: [
                  Container(
                    width: 38,
                    height: 4,
                    decoration: const ShapeDecoration(
                      shape: StadiumBorder(),
                      color: AppColors.avatar,
                    ),
                  ),
                  Expanded(
                    child: ListView(children: [
                      Row(children: [
                        const Expanded(
                          child: Text('All services', style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w700,
                            color: AppColors.text,
                          )),
                        ),
                        TextButton(
                          onPressed: selected.isEmpty ? null : () => setState(selected.clear),
                          child: const Text('Clear'),
                        ),
                      ]),
                      const Text('Choose one or more. Each shop must offer all your selections.',
                          style: TextStyle(color: AppColors.secondary, fontSize: 13)),
                      const SizedBox(height: 12),
                      for (final service in serviceCatalog)
                        _ServiceRow(
                          service: service,
                          price: prices[service],
                          checked: selected.contains(service.id),
                          onTap: () => setState(() {
                            if (!selected.add(service.id)) {
                              selected.remove(service.id);
                            }
                          }),
                        ),
                    ]),
                  ),
                  const SizedBox(height: 10),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      minimumSize: const Size(double.infinity, 48),
                    ),
                    onPressed: () => Navigator.pop(context, selected.toList()),
                    child: Text(selected.isEmpty ? 'Show all services' : 'Apply (${selected.length})'),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CustomerServiceGuide extends StatelessWidget {
  const CustomerServiceGuide({
    super.key,
    required this.shops,
    required this.onSelect,
    required this.onViewAll,
    required this.onMap,
  });

  final List<ShopModel> shops;
  final ValueChanged<String> onSelect;
  final VoidCallback onViewAll;
  final VoidCallback onMap;

  @override
  Widget build(BuildContext context) {
    final entries = _startingPrices(shops).entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    return Column(children: [
      if (entries.isNotEmpty) ...[
        Row(children: [
          const Expanded(child: Text('Explore by price', style: TextStyle(
            fontWeight: FontWeight.w700, fontSize: 18, color: AppColors.text,
          ))),
          TextButton(onPressed: onViewAll, child: const Text('View all')),
        ]),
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
      TextButton.icon(
        onPressed: onMap,
        icon: const Icon(Icons.map_outlined, size: 18),
        label: const Text('Explore shops on the map'),
      ),
    ]);
  }
}

class _ServiceRow extends StatelessWidget {
  const _ServiceRow({
    required this.service,
    required this.price,
    required this.onTap,
    this.checked,
  });

  final CatalogService service;
  final int? price;
  final bool? checked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final active = checked == true;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        checked: checked,
        button: checked == null,
        child: Material(
          color: active ? AppColors.avatar : Colors.white70,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: active ? AppColors.primary : AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            dense: true,
            onTap: onTap,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12),
            horizontalTitleGap: 10,
            leading: CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.selected,
              child: Icon(_serviceIcon(service), size: 19, color: AppColors.primary),
            ),
            title: Text(service.name, style: const TextStyle(
              fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.text,
            )),
            subtitle: Text(price == null ? 'No matching shops here' : 'From ${formatRupees(price!)}'),
            trailing: Icon(
              checked == null ? Icons.chevron_right_rounded :
              active ? Icons.check_circle_rounded : Icons.circle_outlined,
              color: active ? AppColors.primary : AppColors.secondary,
              size: 21,
            ),
          ),
        ),
      ),
    );
  }
}

IconData _serviceIcon(CatalogService service) {
  switch (service.id) {
    case 'haircut': return Icons.content_cut_rounded;
    case 'beard': return Icons.face_rounded;
    case 'colouring': return Icons.palette_outlined;
    case 'hair_wash': return Icons.shower_outlined;
    case 'facial_wash': return Icons.water_drop_outlined;
    case 'facial_treatment': return Icons.spa_outlined;
    case 'styling': return Icons.auto_awesome_outlined;
    case 'shaving': return Icons.face_retouching_natural;
    default: return Icons.brush_outlined;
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
    const colors = [
      Color(0xFF165942), Color(0xFFE0F3EF),
      Color(0xFFEDF3DE), Color(0xFFE2EEE7),
    ];
    final dark = index == 0;
    final ink = dark ? Colors.white : AppColors.primary;
    return Material(
      color: colors[index],
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(children: [
          Positioned(
            right: -24, bottom: -34,
            child: IgnorePointer(child: Icon(
              _serviceIcon(service), size: 108, color: ink.withAlpha(16),
            )),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                CircleAvatar(
                  radius: 17,
                  backgroundColor: dark ? Colors.white24 : Colors.white70,
                  child: Icon(_serviceIcon(service), color: ink, size: 18),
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