import 'package:flutter/material.dart';

import '../constants/barber_theme.dart';

class BarberTextField extends StatelessWidget {
  const BarberTextField({
    super.key,
    required this.label,
    required this.controller,
    required this.icon,
    this.hint,
    this.keyboardType,
    this.suffixText,
    this.maxLines = 1,
    this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final IconData icon;
  final String? hint;
  final TextInputType? keyboardType;
  final String? suffixText;
  final int maxLines;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: BorderSide(color: c, width: w),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: barberText(12, weight: FontWeight.w800, color: BarberColors.muted)),
          const SizedBox(height: 6),
          TextField(
            controller: controller,
            keyboardType: keyboardType,
            maxLines: maxLines,
            onChanged: onChanged,
            style: barberText(15),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: barberText(15, color: BarberColors.muted),
              prefixIcon: Icon(icon, size: 18),
              prefixIconColor: WidgetStateColor.resolveWith(
                    (s) => s.contains(WidgetState.focused) ? BarberColors.green : BarberColors.muted,
              ),
              suffixText: suffixText,
              filled: true,
              fillColor: BarberColors.surface,
              contentPadding: const EdgeInsets.symmetric(vertical: 15, horizontal: 14),
              enabledBorder: border(BarberColors.line),
              focusedBorder: border(BarberColors.green, 1.5),
            ),
          ),
        ],
      ),
    );
  }
}
