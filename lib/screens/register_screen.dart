import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../widgets/auth_layout.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/primary_button.dart';

import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() =>
      _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final firstNameController = TextEditingController();
  final lastNameController = TextEditingController();
  final phoneController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  final formKey = GlobalKey<FormState>();

  int selectedRole = 0;

  bool get isFormReady =>
      firstNameController.text.trim().isNotEmpty &&
          lastNameController.text.trim().isNotEmpty &&
          phoneController.text.trim().isNotEmpty &&
          emailController.text.trim().isNotEmpty &&
          passwordController.text.isNotEmpty;

  @override
  void dispose() {
    firstNameController.dispose();
    lastNameController.dispose();
    phoneController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  // ---------------- Actions ----------------

  void goToLogin() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const LoginScreen(),
        ),
      );
    }
  }

  void createAccount() {
    if (!formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    // UI demo only
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Registration form completed (UI demo)',
        ),
      ),
    );

    goToLogin();
  }

  // ---------------- UI ----------------

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      isRegister: true,
      selectedRole: selectedRole,
      formKey: formKey,
      onSwitch: goToLogin,

      onRoleChanged: (index) {
        setState(() {
          selectedRole = index;
        });
      },

      children: [
        // First and last name
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: CustomTextField(
                label: 'First name',
                controller: firstNameController,
                icon: Icons.person_outline,
                hintText: 'First name',

                textCapitalization: TextCapitalization.words,
                validator: FieldValidators.requiredField,
                onChanged: (_) => setState(() {}),
              ),
            ),

            const SizedBox(width: 10),

            Expanded(
              child: CustomTextField(
                label: 'Last name',
                controller: lastNameController,
                icon: Icons.person_outline,
                hintText: 'Last name',

                textCapitalization: TextCapitalization.words,
                validator: FieldValidators.requiredField,
                onChanged: (_) => setState(() {}),
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        CustomTextField(
          label: 'Phone number',
          controller: phoneController,
          icon: Icons.phone_outlined,
          hintText: 'Enter your phone number',
          keyboardType: TextInputType.phone,
          validator: FieldValidators.phone,
          onChanged: (_) => setState(() {}),
        ),

        const SizedBox(height: 16),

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
            if (isFormReady) createAccount();
          },
        ),

        const SizedBox(height: 24),

        PrimaryButton(
          label: 'Create account',
          icon: Icons.login,
          onPressed: isFormReady ? createAccount : null,
        ),

        const SizedBox(height: 12),

        Center(
          child: TextButton(
            onPressed: goToLogin,

            child: const Text(
              'Already have an account? Log in',
              style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }
}