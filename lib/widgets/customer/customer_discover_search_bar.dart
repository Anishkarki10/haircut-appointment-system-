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
    return CustomPaint(
      painter: const _MintWaves(),
      child: Container(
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
      ),
    );
  }
}

class _MintWaves extends CustomPainter {
  const _MintWaves();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    for (var i = 0; i < 3; i++) {
      final shift = 9.0 * i;
      final band = Path()
        ..moveTo(-18, h * .45 + shift)
        ..cubicTo(w * .35, h + 42, w * .66, h - shift, w + 18, -14 + shift)
        ..lineTo(w + 18, 24 + shift)
        ..cubicTo(w * .55, h + 50 - shift, w * .25, h - 8, -18, h + shift)
        ..close();
      canvas.drawPath(band, Paint()..color = const Color(0x2636D99B));
    }
  }

  @override
  bool shouldRepaint(_MintWaves oldDelegate) => false;
}