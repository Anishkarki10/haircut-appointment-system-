// Use the ViewModel for sign-in and shared widgets for the form.
// Handles email and Google sign-in, account type selection and verification resend.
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
  // Controllers hold the email and password entered in the login form.
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  // Used to validate the email and password fields together before signing in.
  final formKey = GlobalKey<FormState>();
  // Role index: 0 is customer, 1 is barber and 2 is admin.
  int selectedRole = 0;
  // Keep the account that still needs email verification.
  String? verificationEmail;
  // AuthCooldown from auth_cooldown.dart keeps the resend time for each email.
  final cooldown = AuthCooldown();
  // Trim and lowercase the email so the verification prompt stays with the same account.
  String get emailKey => emailController.text.trim().toLowerCase();
  // Prevents sending multiple verification requests at the same time.
  bool resendingVerification = false;

  bool get isBarber => selectedRole == 1;

  // Block other login actions while sign-in or resend is running.
  bool get isBusy => context.read<UserViewModel>().loading || resendingVerification;

  // Show resend only for the current unverified email, not for admin login.
  bool get showResend => selectedRole != 2 &&
      verificationEmail != null &&
      verificationEmail == emailKey;

  // Get the remaining seconds from AuthCooldown for the entered email.
  int get resendSecondsLeft => cooldown.remaining(emailKey);

  @override
  void initState() {
    super.initState();
    // Set up the initial data or controller when this screen opens.
    emailController.addListener(onEmailChanged);
  }

  // Do not show a verification prompt belonging to another email address.
  void onEmailChanged() {
    // Remove the previous prompt if the email changes.
    if (verificationEmail != null &&
        verificationEmail != emailKey) {
      // Clear the previous verification prompt.
      setState(() => verificationEmail = null);
    }
  }

  // Updates the visible resend countdown using AuthCooldown.
  void watchCooldown() {
    cooldown.watch(() => emailKey, () {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    // Stop the countdown and release both text controllers when leaving Login.
    cooldown.dispose();
    emailController.removeListener(onEmailChanged);
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  // Uses AppMessage to show a message without repeating the message design.
  void showMessage(String message) {
    // Use the shared AppMessage helper from app_message.dart.
    AppMessage.show(context, title: 'Sign in', message: message);
  }

  // Clears the password and opens RegisterScreen.
  void goToRegister() {
    // Ignore another action while the current request is running.
    if (isBusy) return;
    passwordController.clear();
    Navigator.push(context,
        // Reuse RegisterScreen from register_screen.dart.
        MaterialPageRoute(builder: (_) => const RegisterScreen()));
  }

  // Opens ForgotPasswordScreen with the email already entered.
  void goToForgotPassword() {
    if (isBusy) return;
    passwordController.clear();
    Navigator.push(context, MaterialPageRoute(
      // Reuse ForgotPasswordScreen from forgot_password_screen.dart.
      builder: (_) => ForgotPasswordScreen(initialEmail: emailController.text.trim()),
    ));
  }

  // Validates the sign-in details and passes them to UserViewModel.
  Future<void> login() async {
    // Get UserViewModel from user_view_model.dart through Provider to call its actions.
    final userViewModel = context.read<UserViewModel>();
    if (isBusy) return;
    // Stop here if any form field fails validation.
    if (!(formKey.currentState?.validate() ?? false)) return;
    // Close the keyboard before starting the next action.
    FocusScope.of(context).unfocus();
    // Admin authentication has its own role check and navigation.
    if (selectedRole == 2) {
      await loginAsAdmin();
      return;
    }

    // Use the trimmed email for authentication and verification checks.
    final email = emailController.text.trim();
    setState(() => verificationEmail = null);
    // UserViewModel calls UserRepo to check credentials and the selected role.
    final success = await userViewModel.login(
      email,
      passwordController.text,
      role: isBarber ? 'barber' : 'customer',
    );

    // Do not show messages or navigate after the screen closes.
    if (!mounted) return;
    if (success) {
      openHome(isBarber: isBarber);
    } else {
      // Check the error code to decide whether the resend panel is needed.
      final unverified = (userViewModel.error ?? '').contains('email-not-verified');
      setState(() {
        verificationEmail = unverified && emailKey == email.toLowerCase() ? emailKey : null;
      });
      // Only start listening to the countdown if the resend panel is visible.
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
    // The screen may have closed while waiting for an async request.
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
    // Use the shared AuthNavigation helper from auth_navigation.dart.
    final home = AuthNavigation.home(context, 'admin', const LoginScreen());
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => home),
          (route) => false,
    );
  }

  // Requests another verification email and starts the resend cooldown.
  Future<void> resendVerification() async {
    final vm = context.read<UserViewModel>();
    if (isBusy || !showResend) return;
    // Wait until the existing resend countdown has finished.
    if (resendSecondsLeft > 0) return;
    if (!(formKey.currentState?.validate() ?? false)) return;

    final email = emailController.text.trim();
    final password = passwordController.text;
    FocusScope.of(context).unfocus();
    // Preserve the existing cooldown on every request, including failed ones.
    setState(() {
      resendingVerification = true;
      cooldown.start(email);
    });
    watchCooldown();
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

  // Uses UserViewModel for Google sign-in and checks for missing profile details.
  Future<void> loginWithGoogle() async {
    final vm = context.read<UserViewModel>();
    if (vm.loading) return;
    // Google sign-in is only available in the customer workspace.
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
    // Open GoogleProfileScreen if the account still needs its required details.
    if (vm.needsGoogleProfile) {
      // Reuse GoogleProfileScreen from google_profile_screen.dart.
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
    // Watch UserViewModel from user_view_model.dart so the UI updates when its data changes.
    final userViewModel = context.watch<UserViewModel>();
    final loading = userViewModel.loading || resendingVerification;

    // Prevent leaving the form while an authentication request is running.
    return PopScope(
      canPop: !loading,
      // Disable taps during login or verification resend.
      child: AbsorbPointer(
        absorbing: loading,
        // Reuse AuthLayout from auth_layout.dart.
        child: AuthLayout(
          isRegister: false,
          selectedRole: selectedRole,
          // Update the role and remove verification state from the previous role.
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
            // Reuse PasswordField from custom_text_field.dart.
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
            // Reuse PrimaryButton from primary_button.dart.
            PrimaryButton(
              label: loading && !resendingVerification ? 'Signing in...' : 'Log in',
              icon: Icons.login,
              onPressed: loading ? null : login,
            ),
            if (showResend) ...[
              const SizedBox(height: 8),
              // Reuse AuthLoginVerificationPanel from auth_verification_panel.dart.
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
            // Reuse AuthSocialButton from auth_social_button.dart.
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