// Collect the remaining customer details after Google sign-in.
// Completes the missing profile details after Google sign-in.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../constants/shared/app_colors.dart';
import '../../utils/shared/app_validators.dart';
import '../../widgets/shared/validated_fields.dart';
import '../../model/shared/user_model.dart';
import '../../viewmodel/shared/user_view_model.dart';
import '../../widgets/authentication/auth_layout.dart';
import '../../widgets/authentication/auth_contact_fields.dart';
import '../../widgets/shared/app_message.dart';
import '../../widgets/shared/primary_button.dart';
import '../customer/navigation/customer_discover_screen.dart';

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
    // Release the controllers and listeners when this object is disposed.
    firstName.dispose();
    lastName.dispose();
    contact.dispose();
    address.dispose();
    super.dispose();
  }

  Future<void> save() async {
    // Get UserViewModel from user_view_model.dart through Provider to call its actions.
    final vm = context.read<UserViewModel>();
    if (vm.loading || confirmingExit) return;
    if (!vm.needsGoogleProfile || vm.currentEmail.trim().isEmpty) {
      // Use the shared AppMessage helper from app_message.dart.
      AppMessage.show(context, title: 'Sign in again',
          message: 'Cancel setup and reconnect your Google account.', type: MessageType.error);
      return;
    }
    // Stop here if any form field fails validation.
    if (!(formKey.currentState?.validate() ?? false)) return;
    // Close the keyboard before starting the next action.
    FocusScope.of(context).unfocus();
    // Reuse UserModel from user_model.dart.
    final model = UserModel(id: vm.userId!, firstName: firstName.text.trim(),
        lastName: lastName.text.trim(), contact: AppValidators.internationalPhone(contact.text),
        email: vm.currentEmail, address: address.text.trim());
    final success = await vm.completeGoogleProfile(model);
    // The screen may have closed while waiting for an async request.
    if (!mounted) return;
    if (success) {
      AppMessage.show(context, title: 'Account created successfully',
          message: 'Welcome to KapalTime.', type: MessageType.success);
      Navigator.pushAndRemoveUntil(context,
          // Reuse CustomerDiscoverScreen from customer_discover_screen.dart.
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
    // Watch UserViewModel from user_view_model.dart so the UI updates when its data changes.
    final vm = context.watch<UserViewModel>();
    return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop && !vm.loading) cancel();
        },
        // Reuse AuthPage from auth_layout.dart.
        child: AuthPage(
          body: SafeArea(child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: AbsorbPointer(
                absorbing: vm.loading,
                child: Form(key: formKey, child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Reuse AuthBrand from auth_layout.dart.
                    const AuthBrand(),
                    const SizedBox(height: 36),
                    // Reuse AuthTitle from auth_layout.dart.
                    const AuthTitle('Complete your profile'),
                    const SizedBox(height: 12),
                    Text('Signed in with ${vm.currentEmail}', style: const TextStyle(color: AppColors.secondary, fontSize: 14)),
                    const SizedBox(height: 28),
                    // Reuse AuthContactFields from auth_contact_fields.dart.
                    AuthContactFields(
                      firstName: firstName,
                      lastName: lastName,
                      phone: contact,
                      enabled: !vm.loading,
                    ),
                    const SizedBox(height: 16),
                    // Reuse AddressField from validated_fields.dart.
                    AddressField(controller: address, hintText: null,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.done, onSubmitted: (_) => save()),
                    const SizedBox(height: 24),
                    // Reuse PrimaryButton from primary_button.dart.
                    PrimaryButton(label: vm.loading ? 'Saving...' : 'Continue', onPressed: vm.loading ? null : save),
                    Center(child: TextButton(onPressed: vm.loading ? null : cancel,
                        child: const Text('Cancel and sign out', style: TextStyle(color: AppColors.primary)))),
                  ],
                ))),
          )),
        ));
  }
}