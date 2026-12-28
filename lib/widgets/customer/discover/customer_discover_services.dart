// Displays the service shortcut buttons and selected filters on Discover.
import 'package:flutter/material.dart';

import '../../../constants/shared/app_colors.dart';
import '../../../constants/shared/service_catalog.dart';

// Clearing services leaves the price, rating and favourite filters alone.
class DiscoverServices extends StatelessWidget {
  const DiscoverServices({
    super.key, required this.ids, required this.onOpen, required this.onChanged,
  });

  final List<String> ids;
  final VoidCallback? onOpen;
  final ValueChanged<List<String>> onChanged;

  @override
  Widget build(BuildContext context) {
    // Reuse one chip design for the selected service actions.
    Widget shortcut(String label, IconData icon, VoidCallback? onTap) {
      return ActionChip(
        onPressed: onTap,
        avatar: Icon(icon, size: 17, color: AppColors.primary),
        label: Text(label),
        labelStyle: const TextStyle(
          fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text,
        ),
        shape: const StadiumBorder(),
        side: const BorderSide(color: AppColors.avatar),
        backgroundColor: AppColors.selected,
        labelPadding: const EdgeInsets.symmetric(horizontal: 5),
      );
    }

    // Show service shortcuts when no service is selected.
    if (ids.isEmpty) {
      return LayoutBuilder(
        builder: (context, constraints) {
          // Four equal tiles on phones, two per row when space is limited.
          final columns = constraints.maxWidth >= 320 &&
              MediaQuery.textScalerOf(context).scale(12) <= 15 ? 4 : 2;
          const gap = 8.0;
          // Fit the shortcut tiles to the available screen width.
          final width = (constraints.maxWidth - gap * (columns - 1)) / columns;

          Widget tile(String label, IconData icon, VoidCallback? onTap,
              {bool primary = false}) {
            return SizedBox(
              width: width,
              child: DiscoverServiceTile(
                label: label, icon: icon, onTap: onTap, primary: primary,
              ),
            );
          }

          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              tile('All services', Icons.grid_view_rounded, onOpen, primary: true),
              tile('Haircut', Icons.content_cut_rounded, () => onChanged(['haircut'])),
              tile('Beard', Icons.face_rounded, () => onChanged(['beard'])),
              tile('Hair wash', Icons.water_drop_outlined, () => onChanged(['hair_wash'])),
            ],
          );
        },
      );
    }

    // Look up the selected service names from service_catalog.dart instead of storing another list.
    final names = {for (final service in serviceCatalog) service.id: service.name};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              shortcut('Edit services', Icons.tune_rounded, onOpen),
              TextButton(
                onPressed: () => onChanged(const []),
                style: TextButton.styleFrom(foregroundColor: AppColors.primary),
                child: Text(ids.length == 1 ? 'Clear service' : 'Clear all services'),
              ),
            ],
          ),
        ),
        Wrap(
          spacing: 6,
          children: [
            for (final id in ids)
              InputChip(
                label: Text(names[id] ?? id, overflow: TextOverflow.ellipsis),
                labelStyle: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primary,
                ),
                backgroundColor: AppColors.avatar,
                shape: const StadiumBorder(),
                side: BorderSide.none,
                deleteIcon: const Icon(Icons.close_rounded, size: 18),
                deleteIconColor: AppColors.primary,
                deleteButtonTooltipMessage: 'Remove ${names[id] ?? id}',
                onDeleted: () => onChanged(ids.where((item) => item != id).toList()),
              ),
          ],
        ),
      ],
    );
  }
}

// The service shortcuts share the same size, colours and tap style.
class DiscoverServiceTile extends StatelessWidget {
  const DiscoverServiceTile({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.primary = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: primary ? Colors.white : AppColors.primary,
        backgroundColor: primary ? AppColors.primary : AppColors.selected,
        disabledBackgroundColor: AppColors.muted,
        disabledForegroundColor: AppColors.secondary,
        minimumSize: const Size(0, 68),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        side: BorderSide(
          color: primary && onTap != null ? AppColors.primary : AppColors.border,
        ),
        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 21),
          const SizedBox(height: 5),
          Text(label, textAlign: TextAlign.center, maxLines: 2),
        ],
      ),
    );
  }
}
