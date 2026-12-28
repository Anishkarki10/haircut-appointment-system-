// Shared workspace sign-in sheet using the existing authentication flow.
// Lets the customer sign in to a different workspace.
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../constants/shared/app_colors.dart';
import 'customer_workspace_signin_widgets.dart';

class WorkspaceSignInSheet extends StatefulWidget {
  const WorkspaceSignInSheet({
    super.key,
    required this.initialRole,
    required this.onSignIn,
  });

  final String initialRole;

  // Return an error message to keep the form open, or null on success.
  final Future<String?> Function(
      String role,
      String email,
      String password,
      ) onSignIn;

  // Reusable function to open the workspace sheet
  static Future<void> show(
      BuildContext context, {
        required String initialRole,
        required Future<String?> Function(
            String role,
            String email,
            String password,
            ) onSignIn,
      }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      isDismissible: false,
      enableDrag: false,
      builder: (_) => WorkspaceSignInSheet(
        initialRole: initialRole,
        onSignIn: onSignIn,
      ),
    );
  }

  @override
  State<WorkspaceSignInSheet> createState() =>
      _WorkspaceSignInSheetState();
}

class _WorkspaceSignInSheetState
    extends State<WorkspaceSignInSheet> {
  final formKey = GlobalKey<FormState>();

  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  late String selectedRole;

  bool hidePassword = true;
  bool signingIn = false;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    selectedRole = widget.initialRole;
  }

  @override
  void dispose() {
    // Release the controllers and listeners when this object is disposed.
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  // Actions
  void selectRole(String role) {
    if (signingIn || selectedRole == role) return;

    setState(() {
      selectedRole = role;
      errorMessage = null;
      emailController.clear();
      passwordController.clear();
      hidePassword = true;
    });

    formKey.currentState?.reset();
  }

  // Authenticate before closing the existing sheet.
  Future<void> signIn() async {
    if (signingIn || !(formKey.currentState?.validate() ?? false)) return;
    // Close the keyboard before starting the next action.
    FocusScope.of(context).unfocus();
    setState(() {
      signingIn = true;
      errorMessage = null;
    });

    String? error;
    try {
      error = await widget.onSignIn(
        selectedRole,
        emailController.text.trim(),
        passwordController.text,
      );
    } catch (_) {
      error = 'Unable to switch workspace. Please try again.';
    }
    // The screen may have closed while waiting for an async request.
    if (!mounted) return;
    setState(() {
      signingIn = false;
      errorMessage = error;
    });
    if (error == null) Navigator.pop(context);
  }

  // Main UI
  @override
  Widget build(BuildContext context) {
    final keyboardHeight =
        MediaQuery.of(context).viewInsets.bottom;

    return PopScope(
      canPop: !signingIn,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: keyboardHeight,
        ),
        child: Material(
          color: AppColors.background,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(28),
          ),
          clipBehavior: Clip.antiAlias,
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                24, 12, 24, 24,
              ),
              keyboardDismissBehavior:
              ScrollViewKeyboardDismissBehavior.onDrag,
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    // Bottom sheet handle
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius:
                          BorderRadius.circular(8),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.avatar,
                            borderRadius:
                            BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            LucideIcons.lock,
                            color: AppColors.primary,
                            size: 21,
                          ),
                        ),
                        IconButton(
                          onPressed: signingIn ? null : () => Navigator.pop(context),
                          icon: const Icon(
                            LucideIcons.x,
                            size: 21,
                            color: AppColors.secondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'SWITCH WORKSPACE',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.5,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Sign in as ${selectedRole.toLowerCase()}',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.8,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Choose a workspace and enter your credentials.',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.5,
                        color: AppColors.secondary,
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Common role selection
                    Row(
                      children: [
                        // Reuse CustomerWorkspaceRoleOption from customer_workspace_signin_widgets.dart.
                        CustomerWorkspaceRoleOption(
                          label: 'Customer', selected: selectedRole == 'Customer',
                          onTap: signingIn ? null : () => selectRole('Customer'),
                          icon: LucideIcons.userRound,
                        ),
                        const SizedBox(width: 10),
                        CustomerWorkspaceRoleOption(
                          label: 'Barber', selected: selectedRole == 'Barber',
                          onTap: signingIn ? null : () => selectRole('Barber'),
                          icon: LucideIcons.store,
                        ),
                        const SizedBox(width: 10),
                        CustomerWorkspaceRoleOption(
                          label: 'Admin', selected: selectedRole == 'Admin',
                          onTap: signingIn ? null : () => selectRole('Admin'),
                          icon: LucideIcons.shieldCheck,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    // Reuse CustomerWorkspaceSignInField from customer_workspace_signin_widgets.dart.
                    CustomerWorkspaceSignInField(
                      label: 'Email', enabled: !signingIn,
                      hint: 'Enter your email address',
                      controller: emailController,
                      icon: LucideIcons.mail,
                    ),
                    const SizedBox(height: 18),
                    CustomerWorkspaceSignInField(
                      label: 'Password', enabled: !signingIn,
                      hidePassword: hidePassword,
                      onTogglePassword: signingIn ? null : () => setState(() => hidePassword = !hidePassword),
                      onSubmitted: (_) => signIn(),
                      hint: 'Enter your password',
                      controller: passwordController,
                      icon: LucideIcons.lock,
                      isPassword: true,
                    ),
                    if (errorMessage != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        errorMessage!,
                        style: const TextStyle(color: AppColors.danger, fontSize: 13),
                      ),
                    ],
                    const SizedBox(height: 26),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton(
                        onPressed: signingIn ? null : signIn,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                            BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          signingIn ? 'Signing in...' : 'Sign in',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
