import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../constants/customer/discover/customer_discover_style.dart';
import '../../../constants/shared/app_colors.dart';
import '../../../model/shared/shop_model.dart';
import '../../../viewmodel/customer/customer_discover_view_model.dart';
import '../map/customer_map_search_sheet.dart';
import '../../../model/customer/map/customer_map_search_result.dart';

class CustomerDiscoverSearchBar extends StatelessWidget {
  const CustomerDiscoverSearchBar({
    super.key,
    required this.onOpen,
    required this.onMap,
  });

  final ValueChanged<ShopModel> onOpen;
  final ValueChanged<CustomerMapSearchResult?> onMap;

  Future<void> _search(BuildContext context) async {
    final vm = context.read<CustomerDiscoverViewModel>();
    final result = await openCustomerSearch(context,
        shops: vm.searchableShops, initialQuery: vm.searchController.text);
    if (!context.mounted || result == null) return;

    // Places open Maps. A shop opens its details.
    if (result.place != null) {
      vm.setSearch('');
      onMap(result);
    } else if (result.shop != null) {
      onOpen(result.shop!);
    } else {
      if (result.query.isEmpty) {
        vm.showAllShops();
      }
      vm.setSearch(result.query);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CustomerDiscoverViewModel>();
    final controller = vm.searchController;
    final onSearch = vm.discoverLoading ? null : () => _search(context);

    // The field and button open the same search sheet.
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .94),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: AppColors.avatar),
        boxShadow: const [BoxShadow(color: CustomerDiscoverStyle.searchShadow, blurRadius: 15, offset: Offset(0, 5))],
      ),
      child: Row(children: [
        Expanded(child: TextField(
          readOnly: true, controller: controller,
          onTap: onSearch,
          style: const TextStyle(fontSize: 14),
          decoration: InputDecoration(
            border: InputBorder.none, hintText: 'Shop or area',
            prefixIcon: const Icon(Icons.search_rounded, size: 21),
            suffixIcon: controller.text.isEmpty ? null : IconButton(
              onPressed: () => vm.setSearch(''),
              icon: const Icon(Icons.close, size: 17), tooltip: 'Clear search',
            ),
          ),
        )),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 16)),
          onPressed: onSearch,
          child: const Text('Search'),
        ),
      ]),
    );
  }
}