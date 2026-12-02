import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/app_colors.dart';
import '../widgets/app_message.dart';
import '../constants/app_images.dart';
import '../widgets/auth_layout.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/primary_button.dart';
import '../widgets/social_media_card.dart';
import '../viewmodel/user_view_model.dart';
import 'register_screen.dart';
import 'customer_discover.dart';
import 'forgot_password.dart';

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

  bool get isFormReady => emailController.text.trim().isNotEmpty &&
      passwordController.text.isNotEmpty;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  void showMessage(String message) {
    AppMessage.show(context, title: 'Sign in', message: message);
  }

  void goToRegister() {
    if (context.read<UserViewModel>().loading) return;
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => const RegisterScreen()));
  }

  void goToForgotPassword() {
    if (context.read<UserViewModel>().loading) return;
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => ForgotPasswordScreen(initialEmail: emailController.text.trim()),
    ));
  }

  Future<void> login() async {
    final userViewModel = context.read<UserViewModel>();
    if (userViewModel.loading) return;
    if (selectedRole != 0) {
      showMessage('Only Customer authentication is connected right now.');
      return;
    }
    if (!(formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    final success = await userViewModel.login(
      emailController.text.trim(),
      passwordController.text,
    );

    if (!mounted) return;
    if (success) {
      AppMessage.show(
        context,
        title: 'Logged in successfully',
        message: 'Welcome back to KapalTime.',
        type: MessageType.success,
      );

      Navigator.pushAndRemoveUntil(context,
        MaterialPageRoute(builder: (_) => const CustomerDiscoverScreen()),
            (route) => false,
      );
    } else {
      AppMessage.show(context,
        title: 'Unable to log in',
        message: AppMessage.friendlyError(userViewModel.error),
        type: MessageType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final userViewModel = context.watch<UserViewModel>();
    final loading = userViewModel.loading;

    return PopScope(
      canPop: !loading,
      child: AuthLayout(
        isRegister: false,
        selectedRole: selectedRole,
        onRoleChanged: (index) {
          if (!loading) setState(() => selectedRole = index);
        },
        onSwitch: goToRegister,
        formKey: formKey,
        children: [
          CustomTextField(
            label: 'Email',
            controller: emailController,
            icon: Icons.mail_outline,
            hintText: 'you@email.com',
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            validator: FieldValidators.email,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          PasswordField(
            controller: passwordController,
            validator: (value) => (value ?? '').isEmpty ? 'Enter your password' : null,
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) { if (isFormReady && !loading) login(); },
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: loading ? null : goToForgotPassword,
              child: const Text('Forgot password?',
                  style: TextStyle(color: AppColors.primary)),
            ),
          ),
          const SizedBox(height: 12),
          PrimaryButton(
            label: loading ? 'Signing in...' : 'Log in',
            icon: Icons.login,
            onPressed: isFormReady && !loading ? login : null,
          ),
          const SizedBox(height: 16),
          const Row(children: [
            Expanded(child: Divider(color: AppColors.border)),
            Padding(padding: EdgeInsets.symmetric(horizontal: 12),
                child: Text('or', style: TextStyle(color: AppColors.secondary))),
            Expanded(child: Divider(color: AppColors.border)),
          ]),
          const SizedBox(height: 16),
          SocialMediaCard(
            image: AppImages.google,
            label: 'Continue with Google',
            onTap: loading ? null : () => showMessage('Google sign-in is not connected yet.'),
          ),
        ],
      ),
    );
  }
}
