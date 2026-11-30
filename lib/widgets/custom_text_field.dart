import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../constants/app_colors.dart';

class CustomTextField extends StatelessWidget {
  const CustomTextField({
    super.key,
    required this.label,
    required this.controller,
    required this.icon,
    this.hintText,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.next,
    this.textCapitalization = TextCapitalization.none,
    this.obscureText = false,
    this.suffixIcon,
    this.validator,
    this.onChanged,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController controller;
  final IconData icon;
  final String? hintText;

  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final TextCapitalization textCapitalization;

  final bool obscureText;
  final Widget? suffixIcon;

  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  // ---------------- Field Border ----------------

  OutlineInputBorder fieldBorder(Color color) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),

      borderSide: BorderSide(
        color: color,
        width: 1,
      ),
    );
  }

  // ---------------- UI ----------------

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [

        // Field label
        Text(
          label,

          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.secondary,
            letterSpacing: 0,
          ),
        ),

        const SizedBox(height: 8),

        // Input field
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          textCapitalization: textCapitalization,
          obscureText: obscureText,

          validator: validator,
          onChanged: onChanged,
          onFieldSubmitted: onSubmitted,

          cursorColor: AppColors.primary,

          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 16,
            fontWeight: FontWeight.w400,
            color: AppColors.text,
            letterSpacing: 0,
            height: 1.25,
          ),

          decoration: InputDecoration(

            // Placeholder
            hintText: hintText,

            hintStyle: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: AppColors.secondary,
              letterSpacing: 0,
            ),

            // Left icon
            prefixIcon: Icon(
              icon,
              color: AppColors.secondary,
              size: 18,
            ),

            prefixIconConstraints: const BoxConstraints(
              minWidth: 42,
              minHeight: 48,
            ),

            // Right icon
            suffixIcon: suffixIcon,

            filled: true,
            fillColor: AppColors.surface,

            isDense: true,

            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),

            // Borders
            border: fieldBorder(
              AppColors.border,
            ),

            enabledBorder: fieldBorder(
              AppColors.border,
            ),

            focusedBorder: fieldBorder(
              AppColors.primary,
            ),

            errorBorder: fieldBorder(
              AppColors.danger,
            ),

            focusedErrorBorder: fieldBorder(
              AppColors.danger,
            ),

            errorStyle: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              color: AppColors.danger,
              letterSpacing: 0,
            ),
          ),
        ),
      ],
    );
  }
}

// ==================================================
// Reusable Password Field
// ==================================================

class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    this.validator,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;

  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<PasswordField> createState() =>
      _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {

  bool hidden = true;

  @override
  Widget build(BuildContext context) {
    return CustomTextField(
      label: 'Password',

      controller: widget.controller,

      icon: LucideIcons.lock,

      hintText: 'Enter your password',

      textInputAction: TextInputAction.done,

      obscureText: hidden,

      validator:
      widget.validator ?? FieldValidators.password,

      onChanged: widget.onChanged,

      onSubmitted: widget.onSubmitted,

      // Show and hide password
      suffixIcon: IconButton(
        tooltip: hidden
            ? 'Show password'
            : 'Hide password',

        onPressed: () {
          setState(() {
            hidden = !hidden;
          });
        },

        icon: Icon(
          hidden
              ? LucideIcons.eyeOff
              : LucideIcons.eye,

          color: AppColors.secondary,
          size: 18,
        ),
      ),
    );
  }
}

// ==================================================
// Common Frontend Validation
// ==================================================

class FieldValidators {

  // Required fields
  static String? requiredField(String? value) {

    if ((value ?? '').trim().isEmpty) {
      return 'This field is required';
    }

    return null;
  }

  // Email validation
  static String? email(String? value) {

    final email = (value ?? '').trim();

    if (!RegExp(
      r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
    ).hasMatch(email)) {
      return 'Enter a valid email';
    }

    return null;
  }

  // Password validation
  static String? password(String? value) {

    if ((value ?? '').length < 6) {
      return 'Use at least 6 characters';
    }

    return null;
  }

  // Phone number validation
  static String? phone(String? value) {

    final phone = (value ?? '').trim();

    final digits = phone.replaceAll(
      RegExp(r'\D'),
      '',
    );

    if (!RegExp(r'^\+?[0-9 ()-]+$').hasMatch(phone) ||
        digits.length < 7 ||
        digits.length > 15) {

      return 'Enter a valid phone number';
    }

    return null;
  }
}