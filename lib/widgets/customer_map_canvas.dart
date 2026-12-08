import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import 'shop_model.dart';

// Temporary map artwork. Replace this with a real map when shops are connected.
class CustomerMapBackground extends StatelessWidget {
  const CustomerMapBackground({super.key, required this.pan});

  final Offset pan;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _MapPainter(pan),
      child: const SizedBox.expand(),
    );
  }
}

class _MapPainter extends CustomPainter {
  const _MapPainter(this.pan);

  final Offset pan;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFE9EDE3));
    canvas.translate(pan.dx * w, pan.dy * h);

    final park = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.60, h * 0.28, w * 0.92, h * 0.46),
      Radius.circular(w * 0.22),
    );
    canvas.drawRRect(park, Paint()..color = const Color(0xFFD0DDC6));

    // Draw the same soft road colours as the Figma map.
    road(canvas, Offset(w * -0.10, h * -1), Offset(w * 1.30, h * 2), 27);
    road(canvas, Offset(-w, h * 1.22), Offset(w * 0.68, h * 0.48), 33);
    road(canvas, Offset(-w, h * 0.28), Offset(w * 2, h * 1.25), 32);
    road(canvas, Offset(w * -0.75, h * -0.3), Offset(w * -0.05, h * 2), 18);

    final label = TextPainter(
      text: const TextSpan(
        text: 'PARK',
        style: TextStyle(
          color: Color(0xFF82928A),
          fontSize: 10,
          letterSpacing: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    label.paint(canvas, Offset(w * 0.76, h * 0.49));
    label.dispose();
    canvas.restore();
  }

  void road(Canvas canvas, Offset start, Offset end, double width) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width + 1
      ..color = const Color(0xFFD9DFD4);
    canvas.drawLine(start, end, paint);
    paint
      ..strokeWidth = width
      ..color = const Color(0xFFF3F4EF);
    canvas.drawLine(start, end, paint);
    paint
      ..strokeWidth = width * 0.50
      ..color = const Color(0xFFFBFCF8);
    canvas.drawLine(start, end, paint);
  }

  @override
  bool shouldRepaint(covariant _MapPainter oldDelegate) {
    return oldDelegate.pan != pan;
  }
}

class MapShopMarker extends StatelessWidget {
  const MapShopMarker({
    super.key,
    required this.shop,
    required this.selected,
    required this.onTap,
  });

  final ShopModel shop;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Use the same currency as the existing Discover cards.
    final price = shop.startingPrice == null
        ? 'Shop'
        : '£${shop.startingPrice}';
    const shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.only(
        topLeft: Radius.circular(20),
        topRight: Radius.circular(20),
        bottomRight: Radius.circular(20),
        bottomLeft: Radius.circular(4),
      ),
      side: BorderSide(color: Colors.white, width: 3),
    );

    return Semantics(
      button: true,
      selected: selected,
      label: '${shop.name}, $price',
      child: Tooltip(
        message: shop.name,
        child: Material(
          color: selected ? AppColors.primary : AppColors.text,
          elevation: 5,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minWidth: 58),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
              child: Text(
                price,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
