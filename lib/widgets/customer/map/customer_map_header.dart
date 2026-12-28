// Displays map search controls and selected area information.
import 'package:flutter/material.dart';

import '../../../constants/shared/app_colors.dart';

// The map and list use the same search bar and view toggle.
class CustomerMapHeader extends StatelessWidget {
  const CustomerMapHeader({
    super.key,
    required this.label,
    required this.showList,
    required this.onBack,
    required this.onSearch,
    required this.onClear,
    required this.onToggleView,
  });

  final String label;
  final bool showList;
  final VoidCallback onBack;
  final VoidCallback onSearch;
  final VoidCallback onClear;
  final VoidCallback onToggleView;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      elevation: 2,
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back to Discover',
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_rounded, color: AppColors.text),
          ),
          Expanded(
            child: InkWell(
              onTap: onSearch,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Text(
                  label.isEmpty ? 'Search shops or areas' : label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.text, fontSize: 14),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: label.isEmpty ? 'Search shops' : 'Clear search',
            onPressed: label.isEmpty ? onSearch : onClear,
            icon: Icon(label.isEmpty ? Icons.search_rounded : Icons.close_rounded,
                color: AppColors.primary),
          ),
          Container(width: 1, height: 24, color: AppColors.border),
          IconButton(
            tooltip: showList ? 'Switch to map view' : 'Switch to list view',
            onPressed: onToggleView,
            icon: Icon(showList ? Icons.map_outlined : Icons.format_list_bulleted_rounded,
                color: AppColors.primary),
          ),
        ],
      ),
    );
  }
}

// Show the count in the visible area, with retry and location settings.
class CustomerMapAreaLabel extends StatelessWidget {
  const CustomerMapAreaLabel({
    super.key,
    required this.label,
    required this.shopsError,
    this.onRefresh,
    this.onLocationSettings,
  });

  final String label;
  final bool shopsError;
  final VoidCallback? onRefresh;
  final VoidCallback? onLocationSettings;

  @override
  Widget build(BuildContext context) {
    // Show a retry chip if the shop request failed.
    if (shopsError) {
      return ActionChip(
        label: const Text('Could not load shops · Retry'),
        onPressed: onRefresh,
      );
    }
    // Show the location settings action when permission needs attention.
    if (onLocationSettings != null) {
      return Wrap(alignment: WrapAlignment.center, children: [
        Chip(label: Text(label, style: const TextStyle(fontSize: 12))),
        ActionChip(label: const Text('Location settings'),
            onPressed: onLocationSettings),
      ]);
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(label, style: const TextStyle(color: AppColors.secondary, fontSize: 12)),
    );
  }
}