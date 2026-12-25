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
            Text(eyebrow!, style: barberText(11, weight: FontWeight.w600, color: BarberColors.green, spacing: 1.2)),
            const SizedBox(height: 4),
          ],
          // Same size and weight as the customer page headings.
          Semantics(
            header: true,
            child: Text(title, textAlign: textAlign, style: barberText(25, weight: FontWeight.w700, spacing: -0.6, height: 1.15)),
          ),
          if (copy != null) ...[
            const SizedBox(height: 6),
            Text(copy!, textAlign: textAlign, style: barberText(13.5, color: BarberColors.muted, height: 1.4)),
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
          Expanded(child: Text(title, style: barberText(17, weight: FontWeight.w700, spacing: -0.2))),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
