// Use the same fields and validation as the customer profile.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/shared/app_colors.dart';
import '../../utils/shared/app_validators.dart';
import '../../widgets/shared/validated_fields.dart';
import '../../widgets/shared/app_message.dart';
import '../../model/shared/user_model.dart';
import '../../viewmodel/shared/user_view_model.dart';
import '../../widgets/shared/auth_layout.dart';
import '../../widgets/shared/custom_text_field.dart';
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
  DateTime? lastEmailAttempt;
  Timer? resendTimer;
  static const resendCooldown = Duration(seconds: 60);

  int get resendSecondsLeft {
    final attempt = lastEmailAttempt;
    if (attempt == null) return 0;
    final remaining = attempt.add(resendCooldown).difference(DateTime.now());
    if (remaining.inMilliseconds <= 0) return 0;
    return (remaining.inMilliseconds / 1000).ceil();
  }

  void startResendCooldown() {
    resendTimer?.cancel();
    setState(() => lastEmailAttempt = DateTime.now());
    resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {});
      if (resendSecondsLeft == 0) timer.cancel();
    });
  }

  bool get isBarber => selectedRole == 1;

  bool get isBusy => isSubmitting || context.read<UserViewModel>().loading;

  @override
  void dispose() {
    resendTimer?.cancel();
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

  Widget verificationPanel(bool loading) {
    final seconds = resendSecondsLeft;
    final color = alreadyVerified || verificationError == null
        ? AppColors.primary : AppColors.danger;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.surface, AppColors.selected, AppColors.avatar],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(alreadyVerified ? Icons.check_circle_outline :
              Icons.mark_email_unread_outlined, color: color, size: 30),
            ),
          ),
          const SizedBox(height: 14),
          Text(needsSignOut ? 'Finish registration' : alreadyVerified
              ? 'Email verified!' : 'Verify your email',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold,
                  color: AppColors.text)),
          const SizedBox(height: 8),
          Text(registeredEmail ?? '',
              style: const TextStyle(color: AppColors.primary,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text(needsSignOut ? 'Your account is saved. Finish signing out first.' :
          alreadyVerified ? 'Your email is already verified. Log in to continue.' :
          verificationSent ? 'Your account is saved. Check your inbox or spam folder for the verification link.' :
          'Your account is saved, but the verification email could not be sent. You can retry below.',
              style: const TextStyle(color: AppColors.secondary, height: 1.5)),
          if (isBarber) ...[
            const SizedBox(height: 8),
            const Text('The admin must also approve your salon before you can log in.',
                style: TextStyle(color: AppColors.secondary, fontSize: 12)),
          ],
          if (verificationError != null && !alreadyVerified) ...[
            const SizedBox(height: 12),
            AppMessage.inlineError(verificationError!),
          ],
          const SizedBox(height: 16),
          if (needsSignOut)
            PrimaryButton(label: loading ? 'Finishing...' : 'Finish registration',
                onPressed: loading ? null : createAccount)
          else ...[
            if (!alreadyVerified) ...[
              if (seconds > 0) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(value: seconds / 60,
                      minHeight: 4, backgroundColor: AppColors.border,
                      color: AppColors.primary),
                ),
                const SizedBox(height: 12),
              ] else if (!loading) ...[
                const Text('Re-enter your password to request another email.',
                    style: TextStyle(color: AppColors.secondary, fontSize: 12)),
                const SizedBox(height: 10),
                PasswordField(key: const ValueKey('resendPassword'),
                    controller: resendPasswordController,
                    validator: AppValidators.password,
                    onSubmitted: (_) => resendVerification()),
                const SizedBox(height: 12),
              ],
              PrimaryButton(
                label: loading ? 'Please wait...' : seconds > 0
                    ? 'Resend in ${seconds}s' : 'Resend verification email',
                icon: Icons.mail_outline,
                onPressed: loading || seconds > 0 ? null : resendVerification,
              ),
              const SizedBox(height: 8),
            ],
            TextButton(onPressed: loading ? null : goToLogin,
                child: const Text('Go to login',
                    style: TextStyle(color: AppColors.primary,
                        fontWeight: FontWeight.bold))),
          ],
        ],
      ),
    );
  }

  // Keep the live guidance consistent with AppValidators.newPassword.
  Widget passwordRequirement(String label, bool met, bool started) {
    final color = met ? AppColors.primary : AppColors.secondary;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            met ? Icons.check_circle_outline : Icons.radio_button_unchecked,
            size: 16,
            color: started ? color : AppColors.secondary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(label, style: TextStyle(fontSize: 12, color: color)),
          ),
        ],
      ),
    );
  }

  Widget passwordRequirements() {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: passwordController,
      builder: (context, value, child) {
        final password = value.text;
        final started = password.isNotEmpty;
        final valid = AppValidators.newPassword(password) == null;
        final progress = (password.length / 8).clamp(0.0, 1.0).toDouble();
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.surface, AppColors.selected],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                valid ? 'Password meets requirements' : 'Password requirements',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: valid ? AppColors.primary : AppColors.text,
                ),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: password.trim().isEmpty ? 0.0 : progress,
                  minHeight: 4,
                  backgroundColor: AppColors.border,
                  color: password.length > 128
                      ? AppColors.danger : AppColors.primary,
                  semanticsLabel: 'Minimum password length progress',
                ),
              ),
              passwordRequirement('At least 8 characters',
                  started && password.length >= 8, started),
              passwordRequirement('At most 128 characters',
                  started && password.length <= 128, started),
              passwordRequirement('Not only spaces',
                  password.trim().isNotEmpty, started),
              const SizedBox(height: 8),
              const Text(
                'For better security, use a long, unique password.',
                style: TextStyle(fontSize: 12, color: AppColors.secondary),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget passwordMatch() {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: passwordController,
      builder: (context, password, child) {
        return ValueListenableBuilder<TextEditingValue>(
          valueListenable: confirmPasswordController,
          builder: (context, confirmation, child) {
            if (confirmation.text.isEmpty) return const SizedBox.shrink();
            final matches = AppValidators.confirmPassword(
                confirmation.text, password.text) == null;
            final color = matches ? AppColors.primary : AppColors.danger;
            return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(matches ? Icons.check_circle_outline : Icons.info_outline,
                      size: 16, color: color),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      matches ? 'Passwords match' : 'Passwords do not match',
                      style: TextStyle(fontSize: 12, color: color),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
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
          children: registeredEmail != null ? [verificationPanel(loading)] : [
            // Shared name fields keep registration and edit profile consistent.
            LayoutBuilder(builder: (context, constraints) {
              final first = NameField(label: 'First name', controller: firstNameController,
                  hintText: 'First name');
              final last = NameField(label: 'Last name', controller: lastNameController,
                  hintText: 'Last name');
              if (constraints.maxWidth < 340 || MediaQuery.textScalerOf(context).scale(14) > 18) {
                return Column(children: [first, const SizedBox(height: 12), last]);
              }
              return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: first), const SizedBox(width: 10), Expanded(child: last),
              ]);
            }),
            const SizedBox(height: 16),
            NepalPhoneField(controller: phoneController,
                enabled: !loading && !needsSignOut),
            const SizedBox(height: 16),
            EmailField(controller: emailController),
            const SizedBox(height: 16),
            // Only salon owners need to enter salon details.
            if (isBarber) ...[
              CustomTextField(
                label: 'Salon name',
                controller: shopNameController,
                icon: Icons.storefront_outlined,
                hintText: 'Enter your salon name',
                textCapitalization: TextCapitalization.words,
                validator: AppValidators.shopName,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                key: const ValueKey('shopAddress'),
                label: 'Salon address',
                controller: salonAddressController,
                icon: Icons.location_on_outlined,
                hintText: 'Enter your salon address',
                keyboardType: TextInputType.streetAddress,
                textCapitalization: TextCapitalization.words,
                validator: AppValidators.shopAddress,
              ),
            ] else
              AddressField(
                key: const ValueKey('customerAddress'),
                controller: addressController,
              ),
            const SizedBox(height: 16),
            PasswordField(
              key: ValueKey('register-password-$selectedRole'),
              controller: passwordController,
              validator: AppValidators.newPassword,
            ),
            const SizedBox(height: 8),
            passwordRequirements(),
            const SizedBox(height: 16),
            ConfirmPasswordField(
              key: ValueKey('register-confirm-$selectedRole'),
              controller: confirmPasswordController,
              passwordController: passwordController,
              enabled: !loading && !needsSignOut,
              onSubmitted: (_) { if (!loading) createAccount(); },
            ),
            passwordMatch(),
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