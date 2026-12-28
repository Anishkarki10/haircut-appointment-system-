// Shared text input styling for the customer forms.
// Provides reusable text fields with password visibility and validation options.
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../constants/shared/app_colors.dart';
import '../../utils/shared/app_validators.dart';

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

  // Field Border
  OutlineInputBorder fieldBorder(Color color) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(
        color: color,
        width: 1,
      ),
    );
  }

  // UI
  @override
  Widget build(BuildContext context) {
    // All regular customer fields share these styles.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Field label
        Text(
          label,
          style: const TextStyle(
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
          autocorrect: keyboardType != TextInputType.visiblePassword &&
              keyboardType != TextInputType.emailAddress && !obscureText,
          enableSuggestions: keyboardType != TextInputType.visiblePassword &&
              keyboardType != TextInputType.emailAddress && !obscureText,
          textInputAction: textInputAction,
          textCapitalization: textCapitalization,
          obscureText: obscureText,
          validator: validator,
          onChanged: onChanged,
          onFieldSubmitted: onSubmitted,
          cursorColor: AppColors.primary,
          style: const TextStyle(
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
            errorMaxLines: 3,
            errorStyle: const TextStyle(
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

// Reusable Password Field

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
    // Reuse CustomTextField for password entry and pass the password-specific options.
    return CustomTextField(
      label: 'Password',
      controller: widget.controller,
      icon: LucideIcons.lock,
      hintText: 'Enter your password',
      keyboardType: TextInputType.visiblePassword,
      textInputAction: TextInputAction.done,
      obscureText: hidden,
      validator:
      widget.validator ?? AppValidators.legacyPassword,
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