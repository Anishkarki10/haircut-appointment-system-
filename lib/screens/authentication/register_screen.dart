// Use the same fields and validation as the customer profile.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/shared/app_colors.dart';
import '../../utils/shared/app_validators.dart';
import '../../widgets/shared/validated_fields.dart';
import '../../widgets/shared/app_message.dart';
import '../../model/shared/user_model.dart';
import '../../viewmodel/shared/user_view_model.dart';
import '../../widgets/authentication/auth_layout.dart';
import '../../widgets/authentication/auth_contact_fields.dart';
import '../../widgets/authentication/auth_salon_fields.dart';
import '../../widgets/authentication/auth_password_fields.dart';
import '../../widgets/authentication/auth_verification_panel.dart';
import '../../utils/authentication/auth_cooldown.dart';
import '../../widgets/shared/primary_button.dart';
import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final firstNameController = TextEditingController();
  final lastNameController = TextEditingController();
  final phoneController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  final salonAddressController = TextEditingController();
  final addressController = TextEditingController();
  final shopNameController = TextEditingController();
  final resendPasswordController = TextEditingController();
  final formKey = GlobalKey<FormState>();
  final verificationFormKey = GlobalKey<FormState>();
  int selectedRole = 0;
  bool isSubmitting = false;
  bool needsSignOut = false;
  bool validateOnChange = false;
  String? registeredEmail;
  bool verificationSent = false;
  bool alreadyVerified = false;
  String? verificationError;
  final cooldown = AuthCooldown();

  int get resendSecondsLeft => cooldown.remaining(registeredEmail ?? '');

  void startResendCooldown() {
    final email = registeredEmail;
    if (email == null) return;
    setState(() => cooldown.start(email));
    cooldown.watch(() => email, () {
      if (mounted) setState(() {});
    });
  }

  bool get isBarber => selectedRole == 1;

  bool get isBusy => isSubmitting || context.read<UserViewModel>().loading;

  @override
  void dispose() {
    cooldown.dispose();
    resendPasswordController.dispose();
    firstNameController.dispose();
    lastNameController.dispose();
    phoneController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    salonAddressController.dispose();
    addressController.dispose();
    shopNameController.dispose();
    super.dispose();
  }

  void showMessage(String message) {
    AppMessage.show(context, title: 'Registration', message: message);
  }

  void goToLogin() {
    if (isBusy || needsSignOut) return;
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacement(context,
          MaterialPageRoute(builder: (_) => const LoginScreen()));
    }
  }

  // Leave the saved account signed out while it awaits verification.
  Future<void> finishRegistration(UserViewModel userViewModel) async {
    final signedOut = await userViewModel.signOut();
    if (!mounted) return;
    if (!signedOut) {
      AppMessage.show(context,
        title: 'Registration pending',
        message: 'Your account is saved. Tap Finish registration to retry signing out.',
        type: MessageType.error,
      );
      return;
    }
    setState(() => needsSignOut = false);
  }

  void showVerificationAlert() {
    if (verificationSent) {
      AppMessage.show(context,
        title: 'Verification email requested',
        message: 'Check your inbox and spam folder, then verify your email before logging in.',
        type: MessageType.success,
      );
    } else {
      AppMessage.show(context,
        title: 'Verification email not sent',
        message: verificationError ?? 'Your account is saved. Try resending the email.',
        type: MessageType.error,
      );
    }
  }

  // Resend using the existing repository flow, which signs out afterwards.
  Future<void> resendVerification() async {
    final email = registeredEmail;
    if (email == null || isBusy || needsSignOut || alreadyVerified ||
        resendSecondsLeft > 0) {
      return;
    }
    if (!(verificationFormKey.currentState?.validate() ?? false)) return;
    final password = resendPasswordController.text;
    final vm = context.read<UserViewModel>();
    FocusScope.of(context).unfocus();
    setState(() => isSubmitting = true);
    startResendCooldown();
    resendPasswordController.clear();
    try {
      final success = await vm.resendVerification(email, password);
      if (!mounted) return;
      final error = vm.error;
      setState(() {
        if (success) verificationSent = true;
        alreadyVerified = (error ?? '').contains('email-already-verified');
        verificationError = success || alreadyVerified ? null :
        AppMessage.friendlyError(error,
            fallback: 'Could not resend the email. Try again later.');
      });
      // If the temporary sign-in could not be cleared, don't allow navigation.
      if (vm.currentEmail.isNotEmpty) {
        setState(() => needsSignOut = true);
        await finishRegistration(vm);
        if (!mounted || needsSignOut) return;
      }
      AppMessage.show(context,
        title: alreadyVerified ? 'Email already verified' : success
            ? 'Verification email requested' : 'Unable to resend email',
        message: alreadyVerified ? 'You can log in now.' : success
            ? 'Check your inbox and spam folder for the new link.'
            : verificationError!,
        type: success || alreadyVerified ? MessageType.success : MessageType.error,
      );
    } finally {
      if (mounted) setState(() => isSubmitting = false);
    }
  }

  Future<void> createAccount() async {
    final userViewModel = context.read<UserViewModel>();
    if (isBusy) return;

    // If sign-out previously failed, do not create a duplicate account.
    if (needsSignOut) {
      setState(() => isSubmitting = true);
      try {
        await finishRegistration(userViewModel);
        if (mounted && !needsSignOut && !alreadyVerified) {
          showVerificationAlert();
        }
      } finally {
        if (mounted) setState(() => isSubmitting = false);
      }
      return;
    }

    if (registeredEmail != null) return;

    if (selectedRole == 2) {
      showMessage('Admin accounts cannot be registered here.');
      return;
    }
    if (!(formKey.currentState?.validate() ?? false)) {
      setState(() => validateOnChange = true);
      AppMessage.show(context, title: 'Check your details',
          message: 'Please correct the highlighted fields before registering.',
          type: MessageType.error);
      return;
    }
    FocusScope.of(context).unfocus();

    final model = UserModel(
      id: '',
      firstName: firstNameController.text.trim(),
      lastName: lastNameController.text.trim(),
      contact: AppValidators.internationalPhone(phoneController.text),
      email: emailController.text.trim(),
      address: (isBarber ? salonAddressController : addressController).text.trim(),
      role: isBarber ? 'barber' : 'customer',
      shopName: isBarber ? shopNameController.text.trim() : '',
    );

    setState(() => isSubmitting = true);
    try {
      final success = await userViewModel.register(
        model.email, passwordController.text, model,
      );
      if (!mounted) return;
      if (!success) {
        AppMessage.show(context,
          title: 'Unable to create account',
          message: AppMessage.friendlyError(userViewModel.error),
          type: MessageType.error,
        );
        return;
      }
      // Replace the registration form instead of validating cleared fields.
      setState(() {
        registeredEmail = model.email;
        verificationSent = userViewModel.verificationSent;
        verificationError = verificationSent ? null : AppMessage.friendlyError(
            userViewModel.verificationError,
            fallback: 'Firebase could not send the email. Try resending it.');
        needsSignOut = true;
        validateOnChange = false;
      });
      passwordController.clear();
      confirmPasswordController.clear();
      final reason = userViewModel.verificationError ?? '';
      if (verificationSent || reason.contains('too-many-requests') ||
          reason.contains('quota-exceeded')) {
        startResendCooldown();
      }
      await finishRegistration(userViewModel);
      if (mounted && !needsSignOut) showVerificationAlert();
    } finally {
      if (mounted) setState(() => isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loading = context.watch<UserViewModel>().loading || isSubmitting;
    String buttonLabel = 'Create account';
    if (needsSignOut) {
      buttonLabel = 'Finish registration';
    }
    if (loading) {
      buttonLabel = 'Creating account...';
      if (needsSignOut) buttonLabel = 'Finishing...';
    }
    return PopScope(
      canPop: !loading && !needsSignOut,
      child: AbsorbPointer(
        absorbing: loading,
        child: AuthLayout(
          isRegister: true,
          selectedRole: selectedRole,
          onRoleChanged: (index) {
            if (!loading && !needsSignOut && registeredEmail == null &&
                selectedRole != index) {
              FocusScope.of(context).unfocus();
              passwordController.clear();
              confirmPasswordController.clear();
              setState(() {
                selectedRole = index;
                validateOnChange = false;
              });
            }
          },
          onSwitch: goToLogin,
          formKey: registeredEmail == null ? formKey : verificationFormKey,
          autovalidateMode: registeredEmail == null && validateOnChange
              ? AutovalidateMode.always : AutovalidateMode.disabled,
          children: registeredEmail != null ? [
            AuthRegisterVerificationPanel(
              email: registeredEmail!,
              loading: loading,
              isBarber: isBarber,
              needsSignOut: needsSignOut,
              alreadyVerified: alreadyVerified,
              verificationSent: verificationSent,
              verificationError: verificationError,
              seconds: resendSecondsLeft,
              resendPasswordController: resendPasswordController,
              onFinish: createAccount,
              onResend: resendVerification,
              onLogin: goToLogin,
            ),
          ] : [
            AuthContactFields(
              firstName: firstNameController,
              lastName: lastNameController,
              phone: phoneController,
              enabled: !loading && !needsSignOut,
              sideBySide: true,
            ),
            const SizedBox(height: 16),
            EmailField(controller: emailController),
            const SizedBox(height: 16),
            // Only salon owners need to enter salon details.
            if (isBarber)
              AuthSalonFields(
                shopName: shopNameController,
                address: salonAddressController,
              )
            else
              AddressField(
                key: const ValueKey('customerAddress'),
                controller: addressController,
              ),
            const SizedBox(height: 16),
            AuthPasswordFields(
              passwordController: passwordController,
              confirmPasswordController: confirmPasswordController,
              selectedRole: selectedRole,
              enabled: !loading && !needsSignOut,
              onSubmitted: (_) { if (!loading) createAccount(); },
            ),
            const SizedBox(height: 24),
            PrimaryButton(
              label: buttonLabel,
              icon: Icons.login,
              onPressed: loading ? null : createAccount,
            ),
            const SizedBox(height: 12),
            Center(child: TextButton(
              onPressed: loading || needsSignOut ? null : goToLogin,
              child: const Text('Already have an account? Log in',
                  style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
            )),
          ],
        ),
      ),
    );
  }
}