import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../constants/shared/app_palette.dart';
import 'kapal_brand.dart';
import 'auth_role_card.dart';

// Login and registration share this layout.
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

  // Shared login and registration tab styling.
  Widget tab(
      String title,
      bool selected,
      AppPalette colors,
      ) {
    return Expanded(
      child: GestureDetector(
        onTap: selected ? null : onSwitch,

        child: Container(
          constraints: const BoxConstraints(minHeight: 44),

          padding: const EdgeInsets.symmetric(
            vertical: 10,
            horizontal: 4,
          ),

          decoration: BoxDecoration(
            color: selected
                ? colors.surface
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),

          child: Center(
            child: Text(
              title,
              style: TextStyle(
                color: selected
                    ? colors.text
                    : colors.secondary,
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
    final colors = AppPalette.of(context);

    return AuthPage(
      body: SafeArea(
        top: false,

        child: SingleChildScrollView(
          padding: EdgeInsets.zero,

          keyboardDismissBehavior:
          ScrollViewKeyboardDismissBehavior.onDrag,

          child: Column(
            children: [
              KapalBrand.header(
                top: MediaQuery.paddingOf(context).top,
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(
                  24, 6, 24, 32,
                ),

                child: Form(
                  key: formKey,
                  autovalidateMode: autovalidateMode,

                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,

                    children: [
                      _AuthHeader(isRegister: isRegister),

                      const SizedBox(height: 24),

                      // Login and registration tabs.
                      Container(
                        padding: const EdgeInsets.all(4),

                        decoration: BoxDecoration(
                          color: colors.muted,
                          borderRadius:
                          BorderRadius.circular(16),
                        ),

                        child: Row(
                          children: [
                            tab('Log in', !isRegister, colors),
                            tab('Register', isRegister, colors),
                          ],
                        ),
                      ),

                      const SizedBox(height: 14),

                      // Select the account role.
                      Row(
                        children: [
                          for (
                          int i = 0;
                          i < (isRegister ? 2 : roles.length);
                          i++
                          ) ...[
                            if (i > 0)
                              const SizedBox(width: 10),

                            AuthRoleCard(
                              label: roles[i],
                              icon: roleIcons[i],
                              selected: selectedRole == i,
                              onTap: () => onRoleChanged(i),
                            ),
                          ],
                        ],
                      ),

                      const SizedBox(height: 20),

                      // Content supplied by each auth screen.
                      ...children,
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Shared background and font for authentication pages.
class AuthPage extends StatelessWidget {
  const AuthPage({
    super.key,
    required this.body,
  });

  final Widget body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppPalette.of(context);

    return Theme(
      data: theme.copyWith(
        textTheme: theme.textTheme.apply(
          fontFamily: GoogleFonts.dmSans().fontFamily,
        ),
      ),

      child: Scaffold(
        backgroundColor: colors.authBackground,
        resizeToAvoidBottomInset: true,
        body: body,
      ),
    );
  }
}

// Reuse the existing KapalTime brand.
class AuthBrand extends StatelessWidget {
  const AuthBrand({super.key});

  @override
  Widget build(BuildContext context) {
    return const KapalBrand.compact();
  }
}

// Shared authentication heading.
class AuthTitle extends StatelessWidget {
  const AuthTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = AppPalette.of(context);

    return Text(
      title,
      style: GoogleFonts.playfairDisplay(
        color: colors.text,
        fontSize: 24,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.45,
        height: 1.3,
      ),
    );
  }
}

class _AuthHeader extends StatelessWidget {
  const _AuthHeader({
    required this.isRegister,
  });

  final bool isRegister;

  @override
  Widget build(BuildContext context) {
    final colors = AppPalette.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Text(
          'WELCOME',
          style: TextStyle(
            color: colors.primary,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.8,
          ),
        ),

        const SizedBox(height: 5),

        AuthTitle(
          isRegister
              ? 'Create your account.'
              : 'Good to see you.',
        ),

        const SizedBox(height: 7),

        Text(
          isRegister
              ? "A few details and you're ready to get started."
              : 'Choose your role, then sign in.',

          style: TextStyle(
            color: colors.secondary,
            fontSize: 14,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}