import 'package:flutter/material.dart';

import '../constants/barber_theme.dart';

enum BarberTone { green, amber, red, grey }


class BarberBadge extends StatelessWidget {
  const BarberBadge(this.label, {super.key, this.tone = BarberTone.green});
  final String label;
  final BarberTone tone;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = switch (tone) {
      BarberTone.green => (BarberColors.greenDark, BarberColors.mint),
      BarberTone.amber => (BarberColors.amberText, BarberColors.amberSoft),
      BarberTone.red => (BarberColors.redText, BarberColors.redBadge),
      BarberTone.grey => (BarberColors.muted, BarberColors.soft),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: barberText(11, weight: FontWeight.w800, color: fg, height: 1)),
    );
  }
}
