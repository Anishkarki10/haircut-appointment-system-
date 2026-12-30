import 'package:flutter/material.dart';

import '../constants/barber_theme.dart';


void showBarberToast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: BarberColors.ink,
      elevation: 0,
      duration: const Duration(milliseconds: 1800),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      margin: const EdgeInsets.fromLTRB(60, 0, 60, 24),
      content: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.check, size: 16, color: BarberColors.paper),
          const SizedBox(width: 7),
          Flexible(child: Text(message, style: barberText(13, color: BarberColors.paper))),
        ],
      ),
    ));
}
