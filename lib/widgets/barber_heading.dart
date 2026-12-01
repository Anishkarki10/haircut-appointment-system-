import 'package:flutter/material.dart';

import '../constants/barber_theme.dart';


class BarberHeading extends StatelessWidget {
  const BarberHeading({super.key, this.eyebrow, required this.title, this.copy, this.center = false});
  final String? eyebrow;
  final String title;
  final String? copy;
  final bool center;

  @override
  Widget build(BuildContext context) {
    final align = center ? CrossAxisAlignment.center : CrossAxisAlignment.start;
    final textAlign = center ? TextAlign.center : TextAlign.start;
    return Padding(
      padding: const EdgeInsets.only(bottom: 23),
      child: Column(
        crossAxisAlignment: align,
        children: [
          if (eyebrow != null) ...[
            Text(eyebrow!, style: barberText(11, weight: FontWeight.w800, color: BarberColors.green, spacing: 1.6)),
            const SizedBox(height: 7),
          ],
          Text(title, textAlign: textAlign, style: barberText(28, weight: FontWeight.w800, spacing: -1, height: 1.13)),
          if (copy != null) ...[
            const SizedBox(height: 9),
            Text(copy!, textAlign: textAlign, style: barberText(14, color: BarberColors.muted, height: 1.5)),
          ],
        ],
      ),
    );
  }
}


class BarberSectionRow extends StatelessWidget {
  const BarberSectionRow(this.title, {super.key, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 25, bottom: 12),
      child: Row(
        children: [
          Expanded(child: Text(title, style: barberText(17, weight: FontWeight.w800))),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
