import 'package:flutter/material.dart';

import '../constants/barber_theme.dart';


class BarberBrandHeader extends StatelessWidget {
  const BarberBrandHeader({super.key, this.trailing});


  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: Image.asset(
              barberLogoAsset,
              width: 38,
              height: 38,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                width: 38,
                height: 38,
                color: BarberColors.green,
                alignment: Alignment.center,
                child: Text('K', style: barberText(18, weight: FontWeight.w800, color: BarberColors.onGreen)),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text('KapalTime', style: barberText(16, weight: FontWeight.w800, color: BarberColors.green, spacing: 2.2)),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
