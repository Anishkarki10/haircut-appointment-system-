// Login and registration share this layout.
import 'package:flutter/material.dart';
import '../../constants/customer/customer_app_colors.dart';
import 'customer_app_logo.dart';
import 'customer_role_card.dart';

class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.isRegister,
    required this.selectedRole,
    required this.onRoleChanged,
    required this.onSwitch,
    required this.formKey,
    required this.children,
    this.autovalidateMode = AutovalidateMode.disabled,
  });

  static const roles = [
    'Customer',
    'Salon owner',
    'Admin',
  ];

  static const roleIcons = [
    Icons.person_outline,
    Icons.storefront_outlined,
    Icons.gpp_good_outlined,
  ];

  final bool isRegister;
  final int selectedRole;
  final ValueChanged<int> onRoleChanged;
  final VoidCallback onSwitch;
  final GlobalKey<FormState> formKey;
  final List<Widget> children;
  final AutovalidateMode autovalidateMode;

  Widget tab(String title, bool selected) {
    return Expanded(
      child: GestureDetector(
        onTap: selected ? null : onSwitch,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.surface
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(
              title,
              style: TextStyle(
                color: selected
                    ? AppColors.text
                    : AppColors.secondary,
                fontWeight: selected
                    ? FontWeight.bold
                    : FontWeight.normal,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.authBackground,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            24, 20, 24, 32,
          ),
          keyboardDismissBehavior:
          ScrollViewKeyboardDismissBehavior.onDrag,
          child: Form(
            key: formKey,
            autovalidateMode: autovalidateMode,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppLogo(),
                const SizedBox(height: 40),
                const Text(
                  'WELCOME',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  isRegister
                      ? 'Create your account.'
                      : 'Good to see you.',
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  isRegister
                      ? "A few details and you're ready to get started."
                      : 'Choose your role, then sign in.',
                  style: const TextStyle(
                    color: AppColors.secondary,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 24),
                // Login and Register tabs
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.muted,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      tab('Log in', !isRegister),
                      tab('Register', isRegister),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                // Role selection. Admin is only for logging in:
                // the super admin account is made by the team.
                Row(
                  children: [
                    for (int i = 0; i < (isRegister ? 2 : roles.length); i++) ...[
                      if (i > 0)
                        const SizedBox(width: 10),
                      RoleCard(
                        label: roles[i],
                        icon: roleIcons[i],
                        selected: selectedRole == i,
                        onTap: () => onRoleChanged(i),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 20),
                // Individual page content
                ...children,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
