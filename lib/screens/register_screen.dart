// Use the same fields and validation as the customer profile.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/app_colors.dart';
import '../utils/app_validators.dart';
import '../widgets/validated_fields.dart';
import '../widgets/app_message.dart';
import '../model/user_model.dart';
import '../viewmodel/user_view_model.dart';
import '../widgets/auth_layout.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/primary_button.dart';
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
  final addressController = TextEditingController();
  final shopNameController = TextEditingController();
  final formKey = GlobalKey<FormState>();
  int selectedRole = 0;
  bool isSubmitting = false;
  bool needsSignOut = false;

  bool get isBarber => selectedRole == 1;

  bool get isBusy => isSubmitting || context.read<UserViewModel>().loading;

  @override
  void dispose() {
    firstNameController.dispose();
    lastNameController.dispose();
    phoneController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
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

  // Firebase signs in new accounts automatically. Finish registration
  // by signing out only AFTER the ViewModel has saved the user document.
  Future<void> finishRegistration(UserViewModel userViewModel) async {
    final verificationSent = userViewModel.verificationSent;
    final wasBarber = isBarber;
    final signedOut = await userViewModel.signOut();
    if (!mounted) return;

    if (!signedOut) {
      AppMessage.show(context,
        title: 'Registration pending',
        message: 'Your details are saved. Tap Finish registration to retry signing out.',
        type: MessageType.error,
      );
      return;
    }

    formKey.currentState?.reset();
    firstNameController.clear();
    lastNameController.clear();
    phoneController.clear();
    emailController.clear();
    passwordController.clear();
    confirmPasswordController.clear();
    addressController.clear();
    shopNameController.clear();

    setState(() {
      needsSignOut = false;
      selectedRole = 0;
    });

    AppMessage.show(context,
      title: verificationSent ? 'Verification email sent' : 'Verification email not sent',
      message: verificationSent
          ? 'Check your inbox or spam folder to complete registration. Verify your email before logging in.'
          '${wasBarber ? ' An admin will also review your shop before you can log in.' : ''}'
          : 'Your details are saved, but email verification is pending. Go to Login, enter your credentials and use Resend verification.',
      type: verificationSent ? MessageType.success : MessageType.error,
    );
    // No navigation. Stay on the Register screen.
  }

  Future<void> createAccount() async {
    final userViewModel = context.read<UserViewModel>();
    if (isBusy) return;

    // If sign-out previously failed, do not create a duplicate account.
    if (needsSignOut) {
      setState(() => isSubmitting = true);
      try {
        await finishRegistration(userViewModel);
      } finally {
        if (mounted) setState(() => isSubmitting = false);
      }
      return;
    }

    if (selectedRole == 2) {
      showMessage('Admin accounts cannot be registered here.');
      return;
    }
    if (!(formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    final model = UserModel(
      id: '',
      firstName: firstNameController.text.trim(),
      lastName: lastNameController.text.trim(),
      contact: AppValidators.internationalPhone(phoneController.text),
      email: emailController.text.trim(),
      address: addressController.text.trim(),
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
      setState(() => needsSignOut = true);
      await finishRegistration(userViewModel);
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
      child: AuthLayout(
        isRegister: true,
        selectedRole: selectedRole,
        onRoleChanged: (index) {
          if (!loading && !needsSignOut) setState(() => selectedRole = index);
        },
        onSwitch: goToLogin,
        formKey: formKey,
        children: [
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
          // Only barbers need to enter shop details.
          if (isBarber) ...[
            CustomTextField(
              label: 'Shop name',
              controller: shopNameController,
              icon: Icons.storefront_outlined,
              hintText: 'Enter your shop name',
              textCapitalization: TextCapitalization.words,
              validator: AppValidators.shopName,
            ),
            const SizedBox(height: 16),
            CustomTextField(
              key: const ValueKey('shopAddress'),
              label: 'Shop address',
              controller: addressController,
              icon: Icons.location_on_outlined,
              hintText: 'Enter your shop address',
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
            controller: passwordController,
            validator: AppValidators.newPassword,
          ),
          const SizedBox(height: 16),
          ConfirmPasswordField(
            controller: confirmPasswordController,
            passwordController: passwordController,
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
    );
  }
}