// Use the ViewModel for sign-in and shared widgets for the form.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/app_colors.dart';
import '../utils/app_validators.dart';
import 'google_profile_screen.dart';
import '../widgets/app_message.dart';
import '../constants/app_images.dart';
import '../widgets/auth_layout.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/validated_fields.dart';
import '../widgets/primary_button.dart';
import '../widgets/social_media_card.dart';
import '../viewmodel/user_view_model.dart';
import '../viewmodel/registration_review_view_model.dart';
import 'admin_review_registrations_screen.dart';
import 'register_screen.dart';
import 'customer_discover.dart';
import 'barber_home_screen.dart';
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
  bool showResend = false;
  DateTime? lastResendAttempt;

  bool get isBarber => selectedRole == 1;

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
    if (!(formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    if (selectedRole == 2) {
      await loginAsAdmin();
      return;
    }

    setState(() => showResend = false);
    final success = await userViewModel.login(
      emailController.text.trim(),
      passwordController.text,
      role: isBarber ? 'barber' : 'customer',
    );

    if (!mounted) return;
    if (success) {
      openHome(isBarber: isBarber);
    } else {
      setState(() => showResend = (userViewModel.error ?? '').contains('email-not-verified'));
      AppMessage.show(context,
        title: showResend ? 'Verify your email' : 'Unable to log in',
        message: AppMessage.friendlyError(userViewModel.error),
        type: MessageType.error,
      );
    }
  }

  // Admins go straight to the new registrations list.
  Future<void> loginAsAdmin() async {
    final vm = context.read<UserViewModel>();
    setState(() => showResend = false);
    final success = await vm.adminLogin(
      emailController.text.trim(),
      passwordController.text,
    );
    if (!mounted) return;
    if (!success) {
      AppMessage.show(context,
        title: 'Unable to log in',
        message: AppMessage.friendlyError(vm.error),
        type: MessageType.error,
      );
      return;
    }
    final navigator = Navigator.of(context);
    final reviews = context.read<RegistrationReviewViewModel>();
    AppMessage.show(context,
      title: 'Logged in successfully',
      message: 'Welcome back, admin.',
      type: MessageType.success,
    );
    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => AdminReviewRegistrationsScreen(
        onLogout: () async {
          if (await vm.signOut() && navigator.mounted) {
            reviews.clear();
            navigator.pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
            );
          }
        },
      )),
          (route) => false,
    );
  }

  Future<void> resendVerification() async {
    final vm = context.read<UserViewModel>();
    if (vm.loading || selectedRole == 2) return;
    if (!(formKey.currentState?.validate() ?? false)) return;
    final now = DateTime.now();
    if (lastResendAttempt != null && now.difference(lastResendAttempt!).inSeconds < 60) {
      showMessage('Please wait 60 seconds between verification requests.');
      return;
    }
    lastResendAttempt = now;
    FocusScope.of(context).unfocus();
    final success = await vm.resendVerification(emailController.text.trim(), passwordController.text);
    if (!mounted) return;
    AppMessage.show(context,
      title: success ? 'Verification email sent' : 'Unable to resend',
      message: success ? 'Check your inbox and spam folder, then log in.' : AppMessage.friendlyError(vm.error),
      type: success ? MessageType.success : MessageType.error,
    );
  }

  Future<void> loginWithGoogle() async {
    final vm = context.read<UserViewModel>();
    if (vm.loading) return;
    if (selectedRole != 0) {
      showMessage('Google Sign-In is available for customers only.');
      return;
    }
    FocusScope.of(context).unfocus();
    final success = await vm.googleLogin();
    if (!mounted) return;
    if (!success) {
      AppMessage.show(context, title: 'Unable to continue with Google',
          message: AppMessage.friendlyError(vm.error, fallback: 'Google Sign-In could not finish. Please try again.'),
          type: MessageType.error);
      return;
    }
    if (vm.needsGoogleProfile) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const GoogleProfileScreen()));
      return;
    }
    openHome();
  }

  // Return to login when the barber signs out.
  Widget buildBarberHome() {
    final navigator = Navigator.of(context);
    final vm = context.read<UserViewModel>();
    return BarberHomeScreen(onLogout: () async {
      if (await vm.signOut() && navigator.mounted) {
        navigator.pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
              (route) => false,
        );
      }
    });
  }

  // Both sign-in methods use the same success message and navigation.
  void openHome({bool isBarber = false}) {
    AppMessage.show(
      context,
      title: 'Logged in successfully',
      message: 'Welcome back to KapalTime.',
      type: MessageType.success,
    );
    final home = isBarber ? buildBarberHome() : const CustomerDiscoverScreen();
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => home),
          (route) => false,
    );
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
          // Shared email field from validated_fields.dart.
          EmailField(controller: emailController),
          const SizedBox(height: 16),
          PasswordField(
            controller: passwordController,
            validator: AppValidators.password,
            onSubmitted: (_) { if (!loading) login(); },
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
            onPressed: loading ? null : login,
          ),
          if (showResend) ...[
            const SizedBox(height: 8),
            TextButton(onPressed: loading ? null : resendVerification,
                child: const Text('Resend verification email', style: TextStyle(color: AppColors.primary))),
          ],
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
            onTap: loading ? null : loginWithGoogle,
          ),
        ],
      ),
    );
  }
}