import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../constants/shared/app_palette.dart';
import '../../utils/shared/app_validators.dart';

// Shared text input styling for light and dark mode.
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

  // Reuse the same border shape.
  OutlineInputBorder fieldBorder(Color color) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: color, width: 1),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppPalette.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: colors.secondary,
            letterSpacing: 0,
          ),
        ),

        const SizedBox(height: 8),

        TextFormField(
          controller: controller,
          keyboardType: keyboardType,

          autocorrect:
          keyboardType != TextInputType.visiblePassword &&
              keyboardType != TextInputType.emailAddress &&
              !obscureText,

          enableSuggestions:
          keyboardType != TextInputType.visiblePassword &&
              keyboardType != TextInputType.emailAddress &&
              !obscureText,

          textInputAction: textInputAction,
          textCapitalization: textCapitalization,
          obscureText: obscureText,
          validator: validator,
          onChanged: onChanged,
          onFieldSubmitted: onSubmitted,

          cursorColor: colors.primary,

          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w400,
            color: colors.text,
            letterSpacing: 0,
            height: 1.25,
          ),

          decoration: InputDecoration(
            hintText: hintText,

            hintStyle: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: colors.secondary,
              letterSpacing: 0,
            ),

            prefixIcon: Icon(
              icon,
              color: colors.secondary,
              size: 18,
            ),

            prefixIconConstraints: const BoxConstraints(
              minWidth: 42,
              minHeight: 48,
            ),

            suffixIcon: suffixIcon,

            filled: true,
            fillColor: colors.surface,
            isDense: true,

            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),

            border: fieldBorder(colors.border),
            enabledBorder: fieldBorder(colors.border),
            focusedBorder: fieldBorder(colors.primary),
            errorBorder: fieldBorder(colors.danger),
            focusedErrorBorder: fieldBorder(colors.danger),

            errorMaxLines: 3,

            errorStyle: TextStyle(
              fontSize: 11,
              color: colors.danger,
              letterSpacing: 0,
            ),
          ),
        ),
      ],
    );
  }
}

// Reusable password field.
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
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool hidden = true;

  @override
  Widget build(BuildContext context) {
    final colors = AppPalette.of(context);

    return CustomTextField(
      label: 'Password',
      controller: widget.controller,
      icon: LucideIcons.lock,
      hintText: 'Enter your password',
      keyboardType: TextInputType.visiblePassword,
      textInputAction: TextInputAction.done,
      obscureText: hidden,
      validator: widget.validator ?? AppValidators.legacyPassword,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,

      // Show or hide the password.
      suffixIcon: IconButton(
        tooltip: hidden ? 'Show password' : 'Hide password',

        onPressed: () {
          setState(() {
            hidden = !hidden;
          });
        },

        icon: Icon(
          hidden ? LucideIcons.eyeOff : LucideIcons.eye,
          color: colors.secondary,
          size: 18,
        ),
      ),
    );
  }
}