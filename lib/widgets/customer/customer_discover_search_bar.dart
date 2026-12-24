import 'package:flutter/material.dart';

import '../../constants/shared/app_colors.dart';

class CustomerDiscoverSearchBar extends StatelessWidget {
  const CustomerDiscoverSearchBar({
    super.key, required this.controller, required this.onSearch, required this.onClear,
  });

  final TextEditingController controller;
  final VoidCallback? onSearch;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    // The field and button open the same search sheet.
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .94),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: AppColors.avatar),
        boxShadow: const [BoxShadow(color: Color(0x15235F46), blurRadius: 15, offset: Offset(0, 5))],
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
              onPressed: onClear,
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