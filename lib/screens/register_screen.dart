import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/app_colors.dart';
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
  final addressController = TextEditingController();
  final formKey = GlobalKey<FormState>();
  int selectedRole = 0;
  bool isSubmitting = false;
  bool needsSignOut = false;

  bool get isBusy => isSubmitting || context.read<UserViewModel>().loading;

  bool get isFormReady => firstNameController.text.trim().isNotEmpty &&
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
    addressController.dispose();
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

  String? validateName(String? value) {
    final error = FieldValidators.requiredField(value);
    if (error != null) return error;
    if (value!.trim().length > 80) return 'Use at most 80 characters';
    return null;
  }

  // Firebase signs in new accounts automatically. Finish registration
  // by signing out only AFTER the ViewModel has saved the user document.
  Future<void> finishRegistration(UserViewModel userViewModel) async {
    final signedOut = await userViewModel.signOut();
    if (!mounted) return;

    if (!signedOut) {
      AppMessage.show(context,
        title: 'Account created',
        message: 'Your account is saved. Tap Finish registration to retry signing out.',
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
    addressController.clear();

    setState(() {
      needsSignOut = false;
      selectedRole = 0;
    });

    AppMessage.show(context,
      title: 'Account created successfully',
      message: userViewModel.verificationSent
          ? 'Check your email and verify your account before logging in.'
          : 'Account saved, but the verification email could not be sent. Use Resend verification on Login.',
      type: MessageType.success,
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

    if (selectedRole != 0) {
      showMessage('Only Customer registration is connected right now.');
      return;
    }
    if (!(formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    final model = UserModel(
      id: '',
      firstName: firstNameController.text.trim(),
      lastName: lastNameController.text.trim(),
      contact: phoneController.text.trim(),
      email: emailController.text.trim(),
      address: addressController.text.trim(),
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
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: CustomTextField(
              label: 'First name', controller: firstNameController,
              icon: Icons.person_outline, hintText: 'First name',
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              validator: validateName, onChanged: (_) => setState(() {}),
            )),
            const SizedBox(width: 10),
            Expanded(child: CustomTextField(
              label: 'Last name', controller: lastNameController,
              icon: Icons.person_outline, hintText: 'Last name',
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              validator: validateName, onChanged: (_) => setState(() {}),
            )),
          ]),
          const SizedBox(height: 16),
          CustomTextField(
            label: 'Phone number', controller: phoneController,
            icon: Icons.phone_outlined, hintText: 'Enter your phone number',
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            validator: (value) => (value ?? '').trim().length > 30
                ? 'Phone number is too long' : FieldValidators.phone(value),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          CustomTextField(
            label: 'Email', controller: emailController,
            icon: Icons.mail_outline, hintText: 'you@email.com',
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            validator: FieldValidators.email,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          CustomTextField(
            label: 'Address (optional)', controller: addressController,
            icon: Icons.location_on_outlined, hintText: 'Enter your address',
            keyboardType: TextInputType.streetAddress,
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.words,
            validator: (value) => (value ?? '').trim().length > 500
                ? 'Use at most 500 characters' : null,
          ),
          const SizedBox(height: 16),
          PasswordField(
            controller: passwordController,
            validator: (value) => (value ?? '').length < 8
                ? 'Use at least 8 characters' : null,
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) { if (isFormReady && !loading) createAccount(); },
          ),
          const SizedBox(height: 24),
          PrimaryButton(
            label: loading ? (needsSignOut ? 'Finishing...' : 'Creating account...')
                : needsSignOut ? 'Finish registration' : 'Create account',
            icon: Icons.login,
            onPressed: !loading && (isFormReady || needsSignOut) ? createAccount : null,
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
