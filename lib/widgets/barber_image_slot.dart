import 'package:flutter/material.dart';

import '../constants/barber_theme.dart';


class BarberImageSlot extends StatelessWidget {
  const BarberImageSlot({super.key, this.assetPath, required this.width, required this.height, this.radius = 11});
  final String? assetPath;
  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: width,
        height: height,
        child: assetPath != null
            ? Image.asset(assetPath!, fit: BoxFit.cover)
            : Container(
          color: BarberColors.soft,
          alignment: Alignment.center,
          child: const Icon(Icons.image_outlined, color: BarberColors.muted, size: 22),
        ),
      ),
    );
  }
}
