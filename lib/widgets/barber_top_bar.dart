import 'package:flutter/material.dart';

import '../constants/barber_theme.dart';
import 'barber_button.dart';

/// Back button + title + optional action.
class BarberTopBar extends StatelessWidget {
  const BarberTopBar({super.key, required this.title, this.onBack, this.action});
  final String title;


  final VoidCallback? onBack;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    // Back button on the left with the title beside it, like the customer pages.
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            BarberIconButton(
              icon: Icons.arrow_back_rounded,
              tooltip: 'Go back',
              onPressed: onBack ?? () => Navigator.maybePop(context),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(title, style: barberText(20, weight: FontWeight.w700, spacing: -0.4, height: 1.2)),
              ),
            ),
            if (action != null) ...[const SizedBox(width: 8), action!],
          ],
        ),
      ),
    );
  }
}
