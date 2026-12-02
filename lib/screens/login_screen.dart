import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_images.dart';
import '../widgets/auth_layout.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/primary_button.dart';
import '../widgets/social_media_card.dart';

import 'register_screen.dart';
import 'customer_discover.dart';
import '../search_barber_shops_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final formKey = GlobalKey<FormState>();

  int selectedRole = 0;

  bool get isFormReady =>
      emailController.text.trim().isNotEmpty &&
          passwordController.text.isNotEmpty;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  // ---------------- Actions ----------------

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void goToRegister() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const RegisterScreen(),
      ),
    );
  }

  void login() {
    if (!formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    // Temporary navigation for UI testing
    if (selectedRole == 0) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const CustomerDiscoverScreen(),
        ),
      );
    } else if (selectedRole == 1) {
      // Open Search Barber Shops screen when logging in as Barber
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const SearchBarberShopsScreen(),
        ),
      );
    } else {
      showMessage(
        '${AuthLayout.roles[selectedRole]} login is coming soon',
      );
    }
  }

  // ---------------- UI ----------------

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      isRegister: false,
      selectedRole: selectedRole,
      formKey: formKey,
      onSwitch: goToRegister,

      onRoleChanged: (index) {
        setState(() {
          selectedRole = index;
        });
      },

      children: [
        CustomTextField(
          label: 'Email',
          controller: emailController,
          icon: Icons.mail_outline,
          hintText: 'you@email.com',
          keyboardType: TextInputType.emailAddress,
          validator: FieldValidators.email,
          onChanged: (_) => setState(() {}),
        ),

        const SizedBox(height: 16),

        PasswordField(
          controller: passwordController,
          onChanged: (_) => setState(() {}),

          onSubmitted: (_) {
            if (isFormReady) login();
          },
        ),

        const SizedBox(height: 8),

        Align(
          alignment: Alignment.centerRight,

          child: TextButton(
            onPressed: () {
              showMessage('Forgot password is coming soon');
            },

            child: const Text(
              'Forgot password?',
              style: TextStyle(
                color: AppColors.primary,
              ),
            ),
          ),
        ),

        const SizedBox(height: 12),

        PrimaryButton(
          label: 'Log in',
          icon: Icons.login,
          onPressed: isFormReady ? login : null,
        ),

        const SizedBox(height: 16),

        const Row(
          children: [
            Expanded(
              child: Divider(color: AppColors.border),
            ),

            Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                'or',
                style: TextStyle(
                  color: AppColors.secondary,
                ),
              ),
            ),

            Expanded(
              child: Divider(color: AppColors.border),
            ),
          ],
        ),

        const SizedBox(height: 16),

        SocialMediaCard(
          image: AppImages.google,
          label: 'Continue with Google',

          onTap: () {
            showMessage('Google sign-in is coming soon');
          },
        ),
      ],
    );
  }
}