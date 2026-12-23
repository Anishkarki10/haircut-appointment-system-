// Login and registration share this layout.
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../constants/shared/app_colors.dart';
import 'app_logo.dart';
import 'role_card.dart';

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
    return AuthPage(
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
                _AuthHeader(isRegister: isRegister),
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

// Only authentication pages override the app's Inter text theme.
class AuthPage extends StatelessWidget {
  const AuthPage({super.key, required this.body});

  final Widget body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        textTheme: theme.textTheme.apply(
          fontFamily: GoogleFonts.dmSans().fontFamily,
        ),
      ),
      child: Scaffold(
        backgroundColor: AppColors.authBackground,
        resizeToAvoidBottomInset: true,
        body: body,
      ),
    );
  }
}

class AuthBrand extends StatelessWidget {
  const AuthBrand({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Row(
          children: [
            const AppLogo(size: 38, showText: false),
            const SizedBox(width: 10),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.60),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.only(right: 3),
                  child: Text(
                    'KapalTime',
                    style: GoogleFonts.playfairDisplay(
                      color: AppColors.primary,
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      fontStyle: FontStyle.italic,
                      letterSpacing: -0.8,
                    ),
                  ),
                ),
              ),
            ),

          ],
        );
      },
    );
  }
}

class AuthTitle extends StatelessWidget {
  const AuthTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: GoogleFonts.playfairDisplay(
        color: AppColors.text,
        fontSize: 24,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.45,
        height: 1.3,
      ),
    );
  }
}

class _AuthHeader extends StatelessWidget {
  const _AuthHeader({required this.isRegister});

  final bool isRegister;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AuthBrand(),
        const SizedBox(height: 28),
        const Text(
          'WELCOME',
          style: TextStyle(
            color: AppColors.primary,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.8,
          ),
        ),
        const SizedBox(height: 5),
        AuthTitle(isRegister ? 'Create your account.' : 'Good to see you.'),
        const SizedBox(height: 7),
        Text(
          isRegister
              ? "A few details and you're ready to get started."
              : 'Choose your role, then sign in.',
          style: const TextStyle(
            color: AppColors.secondary,
            fontSize: 14,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}