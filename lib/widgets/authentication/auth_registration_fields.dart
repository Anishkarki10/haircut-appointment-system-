// Contains the password and salon fields used on Register.
import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../utils/shared/app_validators.dart';
import '../shared/validated_fields.dart';
import '../shared/custom_text_field.dart';

class AuthPasswordFields extends StatelessWidget {
  const AuthPasswordFields({
    super.key,
    required this.passwordController,
    required this.confirmPasswordController,
    required this.selectedRole,
    required this.enabled,
    required this.onSubmitted,
  });

  final TextEditingController passwordController;
  final TextEditingController confirmPasswordController;
  final int selectedRole;
  final bool enabled;
  final ValueChanged<String> onSubmitted;

  // Show a check mark as soon as each registration rule is met.
  Widget passwordRequirement(String label, bool met) {
    final color = met ? AppColors.primary : AppColors.secondary;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            met ? Icons.check_circle_outline : Icons.radio_button_unchecked,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(label, style: TextStyle(fontSize: 12, color: color)),
          ),
        ],
      ),
    );
  }

  Widget passwordRequirements() {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: passwordController,
      builder: (context, value, child) {
        final password = value.text;
        // The bar fills only when every check passes, including pasted input.
        final checks = AppValidators.registrationChecks(password);
        final passed = checks.values.where((met) => met).length;
        final valid = passed == checks.length;
        final progress = passed / checks.length;
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.surface, AppColors.selected],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                valid ? 'Password meets requirements' : 'Password requirements',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: valid ? AppColors.primary : AppColors.text,
                ),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: password.trim().isEmpty ? 0.0 : progress,
                  minHeight: 4,
                  backgroundColor: AppColors.border,
                  color: password.length > 128
                      ? AppColors.danger : AppColors.primary,
                  semanticsLabel: 'Password requirements met',
                ),
              ),
              for (final rule in checks.entries)
                passwordRequirement(rule.key, rule.value),
            ],
          ),
        );
      },
    );
  }

  Widget passwordMatch() {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: passwordController,
      builder: (context, password, child) {
        return ValueListenableBuilder<TextEditingValue>(
          valueListenable: confirmPasswordController,
          builder: (context, confirmation, child) {
            if (confirmation.text.isEmpty) return const SizedBox.shrink();
            final matches = AppValidators.confirmPassword(
                confirmation.text, password.text) == null;
            final color = matches ? AppColors.primary : AppColors.danger;
            return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(matches ? Icons.check_circle_outline : Icons.info_outline,
                      size: 16, color: color),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      matches ? 'Passwords match' : 'Passwords do not match',
                      style: TextStyle(fontSize: 12, color: color),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Reuse PasswordField from custom_text_field.dart.
        PasswordField(
          key: ValueKey('register-password-$selectedRole'),
          controller: passwordController,
          validator: AppValidators.registrationPassword,
        ),
        const SizedBox(height: 8),
        passwordRequirements(),
        const SizedBox(height: 16),
        // Reuse ConfirmPasswordField from validated_fields.dart.
        ConfirmPasswordField(
          key: ValueKey('register-confirm-$selectedRole'),
          controller: confirmPasswordController,
          passwordController: passwordController,
          enabled: enabled,
          onSubmitted: onSubmitted,
        ),
        passwordMatch(),
      ],
    );
  }
}

class AuthSalonFields extends StatelessWidget {
  const AuthSalonFields({super.key, required this.shopName, required this.address});

  final TextEditingController shopName;
  final TextEditingController address;
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Reuse CustomTextField from custom_text_field.dart.
        CustomTextField(
          label: 'Salon name',
          controller: shopName,
          icon: Icons.storefront_outlined,
          hintText: 'Enter your salon name',
          textCapitalization: TextCapitalization.words,
          validator: AppValidators.shopName,
        ),
        const SizedBox(height: 16),
        CustomTextField(
          key: const ValueKey('shopAddress'),
          label: 'Salon address',
          controller: address,
          icon: Icons.location_on_outlined,
          hintText: 'Enter your salon address',
          keyboardType: TextInputType.streetAddress,
          textCapitalization: TextCapitalization.words,
          validator: AppValidators.shopAddress,
        ),
      ],
    );
  }
}
