// Use the ViewModel for sign-in and shared widgets for the form.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/shared/app_colors.dart';
import '../../utils/shared/app_validators.dart';
import 'google_profile_screen.dart';
import '../../widgets/shared/app_message.dart';
import '../../constants/shared/app_images.dart';
import '../../widgets/shared/auth_layout.dart';
import '../../widgets/shared/custom_text_field.dart';
import '../../widgets/shared/validated_fields.dart';
import '../../widgets/shared/primary_button.dart';
import '../../widgets/shared/social_media_card.dart';
import '../../viewmodel/shared/user_view_model.dart';
import '../../viewmodel/registration_review_view_model.dart';
import '../admin_home_screen.dart';
import 'register_screen.dart';
import '../customer/customer_discover_screen.dart';
import '../barber_home_screen.dart';
import 'forgot_password_screen.dart';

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
  static const resendCooldown = Duration(seconds: 60);
  String? verificationEmail;
  final attempts = <String, DateTime>{};
  String get emailKey => emailController.text.trim().toLowerCase();
  Timer? resendTimer;
  bool resendingVerification = false;

  bool get isBarber => selectedRole == 1;

  bool get showResend => selectedRole != 2 &&
      verificationEmail != null &&
      verificationEmail == emailKey;

  int get resendSecondsLeft {
    final attempt = attempts[emailKey];
    if (attempt == null) return 0;
    final remaining = attempt.add(resendCooldown).difference(DateTime.now());
    if (remaining.inMilliseconds <= 0) return 0;
    return (remaining.inMilliseconds / 1000).ceil().clamp(0, resendCooldown.inSeconds).toInt();
  }

  @override
  void initState() {
    super.initState();
    emailController.addListener(onEmailChanged);
  }

  // Do not show a verification prompt belonging to another email address.
  void onEmailChanged() {
    if (verificationEmail != null &&
        verificationEmail != emailKey) {
      setState(() => verificationEmail = null);
    }
  }

  void startResendCooldown() {
    setState(() => attempts[emailKey] = DateTime.now());
    watchCooldown();
  }

  void watchCooldown() {
    resendTimer?.cancel();
    if (resendSecondsLeft == 0) return;
    resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {});
      if (resendSecondsLeft == 0) timer.cancel();
    });
  }

  @override
  void dispose() {
    resendTimer?.cancel();
    emailController.removeListener(onEmailChanged);
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  void showMessage(String message) {
    AppMessage.show(context, title: 'Sign in', message: message);
  }

  void goToRegister() {
    if (context.read<UserViewModel>().loading || resendingVerification) return;
    passwordController.clear();
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => const RegisterScreen()));
  }

  void goToForgotPassword() {
    if (context.read<UserViewModel>().loading || resendingVerification) return;
    passwordController.clear();
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => ForgotPasswordScreen(initialEmail: emailController.text.trim()),
    ));
  }

  Future<void> login() async {
    final userViewModel = context.read<UserViewModel>();
    if (userViewModel.loading || resendingVerification) return;
    if (!(formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    if (selectedRole == 2) {
      await loginAsAdmin();
      return;
    }

    final email = emailController.text.trim();
    setState(() => verificationEmail = null);
    final success = await userViewModel.login(
      email,
      passwordController.text,
      role: isBarber ? 'barber' : 'customer',
    );

    if (!mounted) return;
    if (success) {
      openHome(isBarber: isBarber);
    } else {
      final unverified = (userViewModel.error ?? '').contains('email-not-verified');
      setState(() {
        verificationEmail = unverified && emailKey == email.toLowerCase() ? emailKey : null;
      });
      if (showResend) watchCooldown();
      AppMessage.show(context,
        title: unverified ? 'Verify your email' : 'Unable to log in',
        message: AppMessage.friendlyError(userViewModel.error),
        type: MessageType.error,
      );
    }
  }

  // Admins open the admin panel home.
  Future<void> loginAsAdmin() async {
    final vm = context.read<UserViewModel>();
    setState(() => verificationEmail = null);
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
      MaterialPageRoute(builder: (_) => AdminHomeScreen(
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
    if (vm.loading || resendingVerification || !showResend) return;
    if (resendSecondsLeft > 0) return;
    if (!(formKey.currentState?.validate() ?? false)) return;

    final email = emailController.text.trim();
    final password = passwordController.text;
    FocusScope.of(context).unfocus();
    // Preserve the existing cooldown on every request, including failed ones.
    setState(() => resendingVerification = true);
    startResendCooldown();
    try {
      final success = await vm.resendVerification(email, password);
      if (!mounted) return;
      if ((vm.error ?? '').contains('email-already-verified') &&
          verificationEmail == email.toLowerCase()) {
        setState(() => verificationEmail = null);
      }
      AppMessage.show(context,
        title: success ? 'Verification email sent' : 'Unable to resend',
        message: success ? 'Check your inbox and spam folder, then log in.' : AppMessage.friendlyError(vm.error),
        type: success ? MessageType.success : MessageType.error,
      );
    } finally {
      if (mounted) setState(() => resendingVerification = false);
    }
  }

  // Keep the verification action in the existing scrollable login form.
  Widget verificationPanel(bool loading) {
    final seconds = resendSecondsLeft;
    final disabled = loading || resendingVerification || seconds > 0;
    String buttonLabel = 'Resend verification email';
    if (seconds > 0) buttonLabel = 'Resend in ${seconds}s';
    if (resendingVerification) buttonLabel = 'Sending verification email...';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.surface, AppColors.selected, AppColors.avatar],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.mark_email_unread_outlined,
                  color: AppColors.primary, size: 22),
              SizedBox(width: 10),
              Expanded(child: Text('Verify your email',
                  style: TextStyle(color: AppColors.text,
                      fontWeight: FontWeight.w600))),
            ],
          ),
          const SizedBox(height: 6),
          const Text('Check your inbox and spam folder before logging in.',
              style: TextStyle(color: AppColors.secondary, fontSize: 13)),
          const SizedBox(height: 8),
          if (seconds > 0) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: seconds / resendCooldown.inSeconds,
                minHeight: 3,
                backgroundColor: AppColors.border,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 4),
          ],
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: disabled ? null : resendVerification,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
                disabledForegroundColor: AppColors.secondary,
              ),
              child: Text(buttonLabel, textAlign: TextAlign.center),
            ),
          ),
        ],
      ),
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
    final loading = userViewModel.loading || resendingVerification;

    return PopScope(
      canPop: !loading,
      child: AbsorbPointer(
        absorbing: loading,
        child: AuthLayout(
          isRegister: false,
          selectedRole: selectedRole,
          onRoleChanged: (index) {
            if (!loading && index != selectedRole) {
              FocusScope.of(context).unfocus();
              passwordController.clear();
              setState(() {
                selectedRole = index;
                verificationEmail = null;
              });
            }
          },
          onSwitch: goToRegister,
          formKey: formKey,
          children: [
            // Shared email field from validated_fields.dart.
            EmailField(controller: emailController),
            const SizedBox(height: 16),
            PasswordField(
              key: ValueKey(selectedRole),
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
              label: loading && !resendingVerification ? 'Signing in...' : 'Log in',
              icon: Icons.login,
              onPressed: loading ? null : login,
            ),
            if (showResend) ...[
              const SizedBox(height: 8),
              verificationPanel(loading),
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
      ),
    );
  }
}