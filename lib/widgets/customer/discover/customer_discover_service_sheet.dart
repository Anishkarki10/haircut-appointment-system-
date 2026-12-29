// Lets the customer select or clear services in a bottom sheet.
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../constants/customer/discover/customer_discover_style.dart';
import '../../../constants/shared/app_colors.dart';
import '../../../constants/shared/service_catalog.dart';
import '../../../model/shared/shop_model.dart';
import '../../../utils/customer/discover/customer_discover_service_utils.dart';
import '../../../viewmodel/customer/customer_discover_view_model.dart';

class CustomerServiceSheet extends StatefulWidget {
  const CustomerServiceSheet({
    super.key,
    required this.shops,
    required this.initialIds,
  });

  final List<ShopModel> shops;
  final List<String> initialIds;

  // The picker covers the same shops as Recommended.
  static Future<void> open(BuildContext context) async {
    // Get CustomerDiscoverViewModel from customer_discover_view_model.dart through Provider to call its actions.
    final vm = context.read<CustomerDiscoverViewModel>();
    // Close the keyboard before starting the next action.
    FocusScope.of(context).unfocus();
    final ids = await CustomerServiceSheet.show(
      context,
      shops: vm.publishedShops.where((shop) => shop.acceptingClients).toList(),
      initialIds: vm.filters.serviceIds,
    );
    if (context.mounted && ids != null) {
      vm.applyServices(ids);
    }
  }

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
  late final prices = discoverStartingPrices(widget.shops);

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
                colors: CustomerDiscoverStyle.sheetColors,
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
              child: Icon(discoverServiceIcon(service), size: 19, color: AppColors.primary),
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