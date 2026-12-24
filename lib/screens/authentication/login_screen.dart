// Use the ViewModel for sign-in and shared widgets for the form.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/shared/app_colors.dart';
import '../../utils/shared/app_validators.dart';
import 'google_profile_screen.dart';
import '../../widgets/shared/app_message.dart';
import '../../constants/shared/app_images.dart';
import '../../widgets/authentication/auth_layout.dart';
import '../../widgets/authentication/auth_verification_panel.dart';
import '../../utils/authentication/auth_cooldown.dart';
import '../../utils/authentication/auth_navigation.dart';
import '../../widgets/shared/custom_text_field.dart';
import '../../widgets/shared/validated_fields.dart';
import '../../widgets/shared/primary_button.dart';
import '../../widgets/authentication/auth_social_button.dart';
import '../../viewmodel/shared/user_view_model.dart';
import 'register_screen.dart';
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
  String? verificationEmail;
  final cooldown = AuthCooldown();
  String get emailKey => emailController.text.trim().toLowerCase();
  bool resendingVerification = false;

  bool get isBarber => selectedRole == 1;

  bool get showResend => selectedRole != 2 &&
      verificationEmail != null &&
      verificationEmail == emailKey;

  int get resendSecondsLeft => cooldown.remaining(emailKey);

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
    setState(() => cooldown.start(emailKey));
    watchCooldown();
  }

  void watchCooldown() {
    cooldown.watch(() => emailKey, () {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    cooldown.dispose();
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
    AppMessage.show(context,
      title: 'Logged in successfully',
      message: 'Welcome back, admin.',
      type: MessageType.success,
    );
    final home = AuthNavigation.home(context, 'admin', const LoginScreen());
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => home),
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

  // Both sign-in methods use the same success message and navigation.
  void openHome({bool isBarber = false}) {
    AppMessage.show(
      context,
      title: 'Logged in successfully',
      message: 'Welcome back to KapalTime.',
      type: MessageType.success,
    );
    final home = AuthNavigation.home(
      context, isBarber ? 'barber' : 'customer', const LoginScreen(),
    );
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
              AuthLoginVerificationPanel(
                loading: loading,
                resending: resendingVerification,
                seconds: resendSecondsLeft,
                onResend: resendVerification,
              ),
            ],
            const SizedBox(height: 16),
            const Row(children: [
              Expanded(child: Divider(color: AppColors.border)),
              Padding(padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Text('or', style: TextStyle(color: AppColors.secondary))),
              Expanded(child: Divider(color: AppColors.border)),
            ]),
            const SizedBox(height: 16),
            AuthSocialButton(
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