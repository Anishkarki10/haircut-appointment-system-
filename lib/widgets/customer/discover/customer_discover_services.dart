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

    if (ids.isEmpty) {
      return Wrap(
        spacing: 6,
        children: [
          shortcut('All services', Icons.grid_view_rounded, onOpen),
          shortcut('Haircut', Icons.content_cut_rounded, () => onChanged(['haircut'])),
          shortcut('Beard', Icons.face_rounded, () => onChanged(['beard'])),
        ],
      );
    }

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