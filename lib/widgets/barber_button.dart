import 'package:flutter/material.dart';

import '../constants/barber_theme.dart';

enum BarberButtonVariant { primary, secondary, quiet, danger }

class BarberButton extends StatelessWidget {
  const BarberButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = BarberButtonVariant.primary,
    this.icon,
    this.expand = false,
    this.small = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final BarberButtonVariant variant;
  final IconData? icon;
  final bool expand;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border) = switch (variant) {
      BarberButtonVariant.primary => (BarberColors.green, BarberColors.onGreen, null),
      BarberButtonVariant.secondary => (BarberColors.surface, BarberColors.ink, BorderSide(color: BarberColors.line)),
      BarberButtonVariant.quiet => (Colors.transparent, BarberColors.green, null),
      BarberButtonVariant.danger => (BarberColors.red, BarberColors.onRed, null),
    };
    final height = small ? 40.0 : (variant == BarberButtonVariant.quiet ? 42.0 : 50.0);

    final child = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[Icon(icon, size: 18, color: fg), const SizedBox(width: 8)],
        // Shortened with "..." rather than overflowing on a narrow screen.
        Flexible(
          child: Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: barberText(small ? 13 : 14.5, weight: FontWeight.w600, color: fg)),
        ),
      ],
    );

    // Same corner radius and label weight as the customer buttons.
    return Opacity(
      opacity: onPressed == null ? 0.45 : 1,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          boxShadow: variant == BarberButtonVariant.primary && onPressed != null
              ? [BoxShadow(color: BarberColors.green.withValues(alpha: 0.15), blurRadius: 18, offset: const Offset(0, 8))]
              : null,
        ),
        child: Material(
          color: bg,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15), side: border ?? BorderSide.none),
          child: InkWell(
            borderRadius: BorderRadius.circular(15),
            onTap: onPressed,
            child: Container(
              height: height,
              width: expand ? double.infinity : null,
              padding: EdgeInsets.symmetric(horizontal: variant == BarberButtonVariant.quiet ? 10 : (small ? 14 : 19)),
              alignment: Alignment.center,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}


class BarberIconButton extends StatelessWidget {
  const BarberIconButton({super.key, required this.icon, this.onPressed, this.size = 48, this.filled = false, this.tooltip});
  final IconData icon;
  final VoidCallback? onPressed;
  final double size;
  final bool filled;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    // Rounded square like the customer header buttons.
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(size * 0.31),
      side: BorderSide(color: filled ? BarberColors.green : BarberColors.line),
    );
    final button = Material(
      color: filled ? BarberColors.green : BarberColors.surface,
      shape: shape,
      child: InkWell(
        customBorder: shape,
        onTap: onPressed,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, size: size * 0.44, color: filled ? BarberColors.onGreen : BarberColors.green),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}
