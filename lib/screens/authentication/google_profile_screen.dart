// Collect the remaining customer details after Google sign-in.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../constants/shared/app_colors.dart';
import '../../utils/shared/app_validators.dart';
import '../../widgets/shared/validated_fields.dart';
import '../../model/shared/user_model.dart';
import '../../viewmodel/shared/user_view_model.dart';
import '../../widgets/shared/app_logo.dart';
import '../../widgets/shared/app_message.dart';
import '../../widgets/shared/primary_button.dart';
import '../customer/customer_discover_screen.dart';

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
    firstName.dispose();
    lastName.dispose();
    contact.dispose();
    address.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final vm = context.read<UserViewModel>();
    if (vm.loading || confirmingExit) return;
    if (!vm.needsGoogleProfile || vm.currentEmail.trim().isEmpty) {
      AppMessage.show(context, title: 'Sign in again',
          message: 'Cancel setup and reconnect your Google account.', type: MessageType.error);
      return;
    }
    if (!(formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    final model = UserModel(id: vm.userId!, firstName: firstName.text.trim(),
        lastName: lastName.text.trim(), contact: AppValidators.internationalPhone(contact.text),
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

  bool confirmingExit = false;

  Future<void> cancel() async {
    final vm = context.read<UserViewModel>();
    if (vm.loading || confirmingExit) return;
    confirmingExit = true;
    FocusScope.of(context).unfocus();
    final leave = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        scrollable: true,
        title: const Text('Leave profile setup?'),
        content: const Text('You will be signed out and any unsaved details will be lost.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Keep editing')),
          TextButton(onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Sign out')),
        ],
      ),
    );
    confirmingExit = false;
    if (!mounted || leave != true || vm.loading) return;
    final success = await vm.signOut();
    if (!mounted) return;
    if (success) {
      Navigator.pop(context);
    } else {
      AppMessage.show(
        context,
        title: 'Unable to sign out',
        message: AppMessage.friendlyError(vm.error),
        type: MessageType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<UserViewModel>();
    return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop && !vm.loading) cancel();
        },
        child: Scaffold(
          backgroundColor: AppColors.background,
          resizeToAvoidBottomInset: true,
          body: SafeArea(child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: AbsorbPointer(
                absorbing: vm.loading,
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
                    // Same name and phone checks as the register screen.
                    NameField(label: 'First name', controller: firstName),
                    const SizedBox(height: 16),
                    NameField(label: 'Last name', controller: lastName),
                    const SizedBox(height: 16),
                    NepalPhoneField(controller: contact, enabled: !vm.loading),
                    const SizedBox(height: 16),
                    AddressField(controller: address, hintText: null,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.done, onSubmitted: (_) => save()),
                    const SizedBox(height: 24),
                    PrimaryButton(label: vm.loading ? 'Saving...' : 'Continue', onPressed: vm.loading ? null : save),
                    Center(child: TextButton(onPressed: vm.loading ? null : cancel,
                        child: const Text('Cancel and sign out', style: TextStyle(color: AppColors.primary)))),
                  ],
                ))),
          )),
        ));
  }
}