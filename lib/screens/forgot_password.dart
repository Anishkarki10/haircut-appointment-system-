import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../constants/app_colors.dart';
import '../utils/app_validators.dart';
import '../widgets/app_message.dart';
import '../viewmodel/user_view_model.dart';
import '../widgets/app_logo.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/primary_button.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail = ''});
  final String initialEmail;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final emailController = TextEditingController();
  final formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    emailController.text = widget.initialEmail;
  }

  @override
  void dispose() {
    emailController.dispose();
    super.dispose();
  }

  Future<void> sendResetLink() async {
    final userViewModel = context.read<UserViewModel>();
    if (userViewModel.loading) return;
    if (!(formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    final success = await userViewModel.forgetPassword(emailController.text.trim());
    if (!mounted) return;
    // Avoid revealing whether an email address has an account.
    final accepted = success || (userViewModel.error ?? '').contains('user-not-found');
    AppMessage.show(context,
      title: accepted ? 'Reset link requested' : 'Unable to request reset link',
      message: accepted
          ? 'If an account exists, check your email for reset instructions.'
          : AppMessage.friendlyError(userViewModel.error),
      type: accepted ? MessageType.success : MessageType.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final loading = context.watch<UserViewModel>().loading;
    return PopScope(
      canPop: !loading,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
            child: Form(
              key: formKey,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const AppLogo(),
                const SizedBox(height: 36),
                TextButton.icon(
                  onPressed: loading ? null : () => Navigator.maybePop(context),
                  icon: const Icon(LucideIcons.arrowLeft, size: 18),
                  label: const Text('Back to log in'),
                  style: TextButton.styleFrom(foregroundColor: AppColors.primary,
                      padding: EdgeInsets.zero),
                ),
                const SizedBox(height: 48),
                Container(
                  width: 76, height: 76,
                  decoration: BoxDecoration(color: AppColors.avatar,
                      borderRadius: BorderRadius.circular(22)),
                  child: const Icon(LucideIcons.mail, size: 32, color: AppColors.primary),
                ),
                const SizedBox(height: 24),
                const Text('Forgot your password?', style: TextStyle(
                    color: AppColors.text, fontSize: 34, fontWeight: FontWeight.w700,
                    letterSpacing: -0.8, height: 1.1)),
                const SizedBox(height: 12),
                const Text('Enter your registered email address and we will send you a link to reset your password.',
                    style: TextStyle(color: AppColors.secondary, fontSize: 15, height: 1.5)),
                const SizedBox(height: 28),
                CustomTextField(
                  label: 'Email', controller: emailController,
                  icon: LucideIcons.mail, hintText: 'you@email.com',
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                  validator: AppValidators.email,
                  onSubmitted: (_) => sendResetLink(),
                ),
                const SizedBox(height: 24),
                PrimaryButton(label: loading ? 'Sending...' : 'Send reset link',
                    onPressed: loading ? null : sendResetLink),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
