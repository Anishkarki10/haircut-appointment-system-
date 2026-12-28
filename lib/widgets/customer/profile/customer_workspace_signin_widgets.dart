// Provides the role option and sign-in field used by the workspace sheet.
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:haircut_appointment_booking_system/constants/shared/app_colors.dart';
import 'package:haircut_appointment_booking_system/utils/shared/app_validators.dart';

// One card for every workspace choice.
class CustomerWorkspaceRoleOption extends StatelessWidget {
  const CustomerWorkspaceRoleOption({super.key, required this.label,
    required this.icon, required this.selected, this.onTap});
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(
            vertical: 14,
            horizontal: 4,
          ),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primary.withValues(alpha: 0.08)
                : AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? AppColors.primary
                  : AppColors.border,
              width: selected ? 1.3 : 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 22,
                color: selected
                    ? AppColors.primary
                    : AppColors.secondary,
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: selected
                      ? AppColors.primary
                      : AppColors.secondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Share the field design for the email and password in the workspace sheet.
class CustomerWorkspaceSignInField extends StatelessWidget {
  const CustomerWorkspaceSignInField({super.key, required this.label,
    required this.hint, required this.controller, required this.icon,
    required this.enabled, this.isPassword = false, this.hidePassword = true,
    this.onTogglePassword, this.onSubmitted});
  final String label, hint;
  final TextEditingController controller;
  final IconData icon;
  final bool enabled, isPassword, hidePassword;
  final VoidCallback? onTogglePassword;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.secondary,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          enabled: enabled,
          obscureText: isPassword && hidePassword,
          autocorrect: false,
          enableSuggestions: false,
          autofillHints: isPassword
              ? const [AutofillHints.password]
              : const [AutofillHints.email],
          keyboardType: isPassword
              ? TextInputType.visiblePassword
              : TextInputType.emailAddress,
          textInputAction: isPassword
              ? TextInputAction.done
              : TextInputAction.next,
          onFieldSubmitted: onSubmitted,
          validator: isPassword
              ? AppValidators.password
              : AppValidators.email,
          style: const TextStyle(
            fontSize: 14,
            color: AppColors.text,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(
              fontSize: 13,
              color: AppColors.secondary,
            ),
            prefixIcon: Icon(
              icon,
              size: 19,
              color: AppColors.secondary,
            ),
            suffixIcon: isPassword
                ? IconButton(
              onPressed: onTogglePassword,
              icon: Icon(
                hidePassword
                    ? LucideIcons.eye
                    : LucideIcons.eyeOff,
                size: 19,
                color: AppColors.secondary,
              ),
            )
                : null,
            filled: true,
            fillColor: AppColors.surface,
            contentPadding:
            const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: AppColors.border,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: AppColors.primary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
