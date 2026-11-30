import 'package:flutter/material.dart';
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

  OutlineInputBorder fieldBorder(Color color) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: color),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.secondary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),

        const SizedBox(height: 8),

        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          textCapitalization: textCapitalization,
          obscureText: obscureText,
          validator: validator,
          onChanged: onChanged,
          onFieldSubmitted: onSubmitted,

          style: const TextStyle(
            fontSize: 16,
            color: AppColors.text,
          ),

          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: const TextStyle(
              color: AppColors.secondary,
              fontSize: 14,
            ),
            prefixIcon: Icon(
              icon,
              color: AppColors.secondary,
              size: 20,
            ),
            suffixIcon: suffixIcon,
            filled: true,
            fillColor: AppColors.surface,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 16,
            ),
            border: fieldBorder(AppColors.border),
            enabledBorder: fieldBorder(AppColors.border),
            focusedBorder: fieldBorder(AppColors.primary),
            errorBorder: fieldBorder(AppColors.danger),
            focusedErrorBorder: fieldBorder(AppColors.danger),
          ),
        ),
      ],
    );
  }
}

// Reusable password field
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
      icon: Icons.key_outlined,
      hintText: 'Enter your password',
      textInputAction: TextInputAction.done,
      obscureText: hidden,
      validator: widget.validator ?? FieldValidators.password,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,

      suffixIcon: IconButton(
        tooltip: hidden ? 'Show password' : 'Hide password',
        onPressed: () {
          setState(() {
            hidden = !hidden;
          });
        },
        icon: Icon(
          hidden ? Icons.visibility_off : Icons.visibility,
        ),
      ),
    );
  }
}

// Common frontend validation
class FieldValidators {
  static String? requiredField(String? value) {
    return (value ?? '').trim().isEmpty
        ? 'This field is required'
        : null;
  }

  static String? email(String? value) {
    final email = (value ?? '').trim();

    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
        .hasMatch(email)
        ? null
        : 'Enter a valid email';
  }

  static String? password(String? value) {
    return (value ?? '').length < 6
        ? 'Use at least 6 characters'
        : null;
  }

  static String? phone(String? value) {
    final phone = (value ?? '').trim();
    final digits = phone.replaceAll(RegExp(r'\D'), '');

    if (!RegExp(r'^\+?[0-9 ()-]+$').hasMatch(phone) ||
        digits.length < 7 ||
        digits.length > 15) {
      return 'Enter a valid phone number';
    }

    return null;
  }
}