// The header passes the same selected IDs used by the full service picker.
import 'package:flutter/material.dart';
import '../../../constants/shared/service_catalog.dart';

class DiscoverServices extends StatelessWidget {
  const DiscoverServices({
    super.key, required this.ids, required this.onOpen, required this.onChanged,
  });

  final List<String> ids;
  final VoidCallback? onOpen;
  final ValueChanged<List<String>> onChanged;

  @override
  Widget build(BuildContext context) {
    const shortcuts = {'haircut': 'Haircut', 'beard': 'Beard', 'hair_wash': 'Hair wash'};
    final custom = ids.length > 1 || (ids.isNotEmpty && !shortcuts.containsKey(ids.first));

    // Keep the four tabs visible. Tap an active shortcut again to clear it.
    return Column(children: [
      LayoutBuilder(builder: (context, bounds) {
        final row = Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          DiscoverServiceTile(label: 'All services', selected: ids.isEmpty || custom,
              picker: true, onTap: onOpen),
          for (final entry in shortcuts.entries)
            DiscoverServiceTile(
              label: entry.value,
              selected: !custom && ids.contains(entry.key),
              onTap: onOpen == null ? null : () =>
                  onChanged(!custom && ids.contains(entry.key) ? [] : [entry.key]),
            ),
        ]);
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: bounds.maxWidth),
            child: row,
          ),
        );
      }),
      // A service picked from the sheet might have no shortcut of its own.
      if (custom)
        Wrap(spacing: 6, children: [
          for (final id in ids)
            InputChip(
              label: Text(serviceCatalog.where((s) => s.id == id).firstOrNull?.name ?? id),
              onDeleted: () => onChanged(ids.where((item) => item != id).toList()),
            ),
          TextButton(
            onPressed: () => onChanged([]),
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            child: const Text('Clear all'),
          ),
        ]),
    ]);
  }
}

class DiscoverServiceTile extends StatelessWidget {
  const DiscoverServiceTile({
    super.key, required this.label, required this.selected,
    required this.onTap, this.picker = false,
  });

  final String label;
  final bool selected;
  final bool picker;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true, selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          padding: const EdgeInsets.symmetric(horizontal: 5),
          child: Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(mainAxisSize: MainAxisSize.min, children: [
                Text(label, style: TextStyle(fontSize: 13,
                    color: selected ? Colors.white : Colors.white.withValues(alpha: .88),
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
                if (picker) const Icon(Icons.expand_more, size: 16, color: Colors.white),
              ]),
              const SizedBox(height: 7),
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: selected ? 32 : 0, height: 3,
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(4)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}