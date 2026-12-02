import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/app_colors.dart';
import '../model/user_model.dart';
import '../viewmodel/user_view_model.dart';
import '../widgets/auth_layout.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/primary_button.dart';
import 'login_screen.dart';
import 'customer_discover.dart';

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
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  void goToLogin() {
    if (context.read<UserViewModel>().loading) return;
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

  Future<void> createAccount() async {
    final userViewModel = context.read<UserViewModel>();
    if (userViewModel.loading) return;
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

    final success = await userViewModel.register(
      emailController.text.trim(), passwordController.text, model,
    );

    if (!mounted) return;
    if (success) {
      Navigator.pushAndRemoveUntil(context,
        MaterialPageRoute(builder: (_) => const CustomerDiscoverScreen()),
            (route) => false,
      );
    } else {
      showMessage(userViewModel.error ?? 'Registration failed');
    }
  }

  @override
  Widget build(BuildContext context) {
    final loading = context.watch<UserViewModel>().loading;
    return PopScope(
      canPop: !loading,
      child: AuthLayout(
        isRegister: true,
        selectedRole: selectedRole,
        onRoleChanged: (index) {
          if (!loading) setState(() => selectedRole = index);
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
            label: loading ? 'Creating account...' : 'Create account',
            icon: Icons.login,
            onPressed: isFormReady && !loading ? createAccount : null,
          ),
          const SizedBox(height: 12),
          Center(child: TextButton(
            onPressed: loading ? null : goToLogin,
            child: const Text('Already have an account? Log in',
                style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
          )),
        ],
      ),
    );
  }
}
