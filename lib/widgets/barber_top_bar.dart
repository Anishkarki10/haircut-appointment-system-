import 'package:flutter/material.dart';

import '../constants/barber_theme.dart';
import 'barber_button.dart';

/// Back button + centred title + optional action (Figma `topbar`).
class BarberTopBar extends StatelessWidget {
  const BarberTopBar({super.key, required this.title, this.onBack, this.action});
  final String title;


  final VoidCallback? onBack;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: SizedBox(
        height: 48,
        child: Row(
          children: [
            SizedBox(
              width: 48,
              child: BarberIconButton(
                icon: Icons.arrow_back,
                tooltip: 'Go back',
                onPressed: onBack ?? () => Navigator.maybePop(context),
              ),
            ),
            Expanded(
              child: Text(title, textAlign: TextAlign.center, style: barberText(16, weight: FontWeight.w800)),
            ),
            SizedBox(width: 48, child: Align(alignment: Alignment.centerRight, child: action)),
          ],
        ),
      ),
    );
  }
}
