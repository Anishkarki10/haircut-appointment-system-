import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/app_colors.dart';
import '../model/user_model.dart';
import '../viewmodel/user_view_model.dart';
import '../widgets/app_logo.dart';
import '../widgets/app_message.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/primary_button.dart';
import 'customer_discover.dart';

class GoogleProfileScreen extends StatefulWidget {
  const GoogleProfileScreen({super.key});
  @override
  State<GoogleProfileScreen> createState() => _GoogleProfileScreenState();
}

class _GoogleProfileScreenState extends State<GoogleProfileScreen> {
  final formKey = GlobalKey<FormState>();
  final firstName = TextEditingController();
  final lastName = TextEditingController();
  final contact = TextEditingController();
  final address = TextEditingController();

  @override
  void dispose() {
    firstName.dispose(); lastName.dispose(); contact.dispose(); address.dispose();
    super.dispose();
  }

  String? validateName(String? value) {
    final name = (value ?? '').trim();
    if (name.isEmpty) return 'Enter your name';
    if (name.length > 80) return 'Use at most 80 characters';
    return null;
  }

  Future<void> save() async {
    final vm = context.read<UserViewModel>();
    if (vm.loading || !vm.needsGoogleProfile) return;
    if (!(formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    final model = UserModel(id: vm.userId!, firstName: firstName.text.trim(),
        lastName: lastName.text.trim(), contact: contact.text.trim(),
        email: vm.currentEmail, address: address.text.trim());
    final success = await vm.completeGoogleProfile(model);
    if (!mounted) return;
    if (success) {
      AppMessage.show(context, title: 'Account created successfully',
          message: 'Welcome to KapalTime.', type: MessageType.success);
      Navigator.pushAndRemoveUntil(context,
          MaterialPageRoute(builder: (_) => const CustomerDiscoverScreen()), (route) => false);
    } else {
      AppMessage.show(context, title: 'Unable to save profile',
          message: AppMessage.friendlyError(vm.error), type: MessageType.error);
    }
  }

  Future<void> cancel() async {
    final vm = context.read<UserViewModel>();
    if (vm.loading) return;
    final success = await vm.signOut();
    if (!mounted) return;
    if (success) Navigator.pop(context);
    else AppMessage.show(context, title: 'Unable to sign out',
        message: AppMessage.friendlyError(vm.error), type: MessageType.error);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<UserViewModel>();
    return PopScope(canPop: false, child: Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(key: formKey, child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppLogo(),
            const SizedBox(height: 36),
            const Text('Complete your profile', style: TextStyle(fontSize: 32,
                fontWeight: FontWeight.w700, color: AppColors.text, letterSpacing: -0.8)),
            const SizedBox(height: 12),
            Text('Signed in with ${vm.currentEmail}', style: const TextStyle(color: AppColors.secondary)),
            const SizedBox(height: 28),
            CustomTextField(label: 'First name', controller: firstName, icon: Icons.person_outline,
                textCapitalization: TextCapitalization.words, validator: validateName),
            const SizedBox(height: 16),
            CustomTextField(label: 'Last name', controller: lastName, icon: Icons.person_outline,
                textCapitalization: TextCapitalization.words, validator: validateName),
            const SizedBox(height: 16),
            CustomTextField(label: 'Phone number', controller: contact, icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone, validator: (v) => (v ?? '').trim().length > 30
                    ? 'Phone number is too long' : FieldValidators.phone(v)),
            const SizedBox(height: 16),
            CustomTextField(label: 'Address (optional)', controller: address, icon: Icons.location_on_outlined,
                keyboardType: TextInputType.streetAddress, validator: (v) => (v ?? '').trim().length > 500
                    ? 'Use at most 500 characters' : null),
            const SizedBox(height: 24),
            PrimaryButton(label: vm.loading ? 'Saving...' : 'Continue', onPressed: vm.loading ? null : save),
            Center(child: TextButton(onPressed: vm.loading ? null : cancel,
                child: const Text('Cancel and sign out', style: TextStyle(color: AppColors.primary)))),
          ],
        )),
      )),
    ));
  }
}
