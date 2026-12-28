// Use the same fields and validation as the customer profile.
// Creates the account and guides the user through email verification.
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
import '../../widgets/authentication/auth_registration_fields.dart';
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
  // Reuse AuthCooldown from auth_cooldown.dart.
  final cooldown = AuthCooldown();

  int get resendSecondsLeft => cooldown.remaining(registeredEmail ?? '');

  // Starts the waiting time before another verification email can be sent.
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
    // Release the controllers and listeners when this object is disposed.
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

  // Uses AppMessage to show a message without repeating the message design.
  void showMessage(String message) {
    // Use the shared AppMessage helper from app_message.dart.
    AppMessage.show(context, title: 'Registration', message: message);
  }

  // Returns to LoginScreen when registration is ready.
  void goToLogin() {
    if (isBusy || needsSignOut) return;
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacement(context,
          // Reuse LoginScreen from login_screen.dart.
          MaterialPageRoute(builder: (_) => const LoginScreen()));
    }
  }

  // Leave the saved account signed out while it awaits verification.
  Future<void> finishRegistration(UserViewModel userViewModel) async {
    final signedOut = await userViewModel.signOut();
    // The screen may have closed while waiting for an async request.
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

  // Shows the result of the verification email request.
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
    // Get UserViewModel from user_view_model.dart through Provider to call its actions.
    final vm = context.read<UserViewModel>();
    // Close the keyboard before starting the next action.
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

  // Validates the registration form and creates the user through UserViewModel.
  Future<void> createAccount() async {
    final userViewModel = context.read<UserViewModel>();
    // Ignore another action while the current request is running.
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

    // Reuse UserModel from user_model.dart.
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
    // Watch UserViewModel from user_view_model.dart so the UI updates when its data changes.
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
        // Reuse AuthLayout from auth_layout.dart.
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
            // Reuse AuthRegisterVerificationPanel from auth_verification_panel.dart.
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
            // Reuse AuthContactFields from auth_contact_fields.dart.
            AuthContactFields(
              firstName: firstNameController,
              lastName: lastNameController,
              phone: phoneController,
              enabled: !loading && !needsSignOut,
              sideBySide: true,
            ),
            const SizedBox(height: 16),
            // Reuse EmailField from validated_fields.dart.
            EmailField(controller: emailController),
            const SizedBox(height: 16),
            // Only salon owners need to enter salon details.
            if (isBarber)
              // Reuse AuthSalonFields from auth_registration_fields.dart.
              AuthSalonFields(
                shopName: shopNameController,
                address: salonAddressController,
              )
            else
              // Reuse AddressField from validated_fields.dart.
              AddressField(
                key: const ValueKey('customerAddress'),
                controller: addressController,
              ),
            const SizedBox(height: 16),
            // Reuse AuthPasswordFields from auth_registration_fields.dart.
            AuthPasswordFields(
              passwordController: passwordController,
              confirmPasswordController: confirmPasswordController,
              selectedRole: selectedRole,
              enabled: !loading && !needsSignOut,
              onSubmitted: (_) { if (!loading) createAccount(); },
            ),
            const SizedBox(height: 24),
            // Reuse PrimaryButton from primary_button.dart.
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