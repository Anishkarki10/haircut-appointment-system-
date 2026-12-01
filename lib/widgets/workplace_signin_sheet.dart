import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../constants/app_colors.dart';

class WorkspaceSignInSheet extends StatefulWidget {
  const WorkspaceSignInSheet({
    super.key,
    required this.initialRole,
    required this.onSuccess,
  });

  final String initialRole;

  final void Function(
      String role,
      String idOrEmail,
      String password,
      ) onSuccess;

  // Reusable function to open the workspace sheet
  static Future<void> show(
      BuildContext context, {
        required String initialRole,
        required void Function(
            String role,
            String idOrEmail,
            String password,
            ) onSuccess,
      }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (_) => WorkspaceSignInSheet(
        initialRole: initialRole,
        onSuccess: onSuccess,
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

  final idController = TextEditingController();
  final passwordController = TextEditingController();

  late String selectedRole;

  bool hidePassword = true;

  @override
  void initState() {
    super.initState();
    selectedRole = widget.initialRole;
  }

  @override
  void dispose() {
    idController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  // ---------------- Actions ----------------

  void selectRole(String role) {
    if (selectedRole == role) return;

    setState(() {
      selectedRole = role;
      idController.clear();
      passwordController.clear();
      hidePassword = true;
    });

    formKey.currentState?.reset();
  }

  void signIn() {
    if (!formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    final role = selectedRole;
    final id = idController.text.trim();
    final password = passwordController.text;
    final onSuccess = widget.onSuccess;

    Navigator.pop(context);

    // UI demo only.
    // Connect actual authentication here later.
    onSuccess(role, id, password);
  }

  // ---------------- Role Option ----------------

  Widget roleOption({
    required String label,
    required IconData icon,
  }) {
    final selected = selectedRole == label;

    return Expanded(
      child: GestureDetector(
        onTap: () => selectRole(label),

        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),

          padding: const EdgeInsets.symmetric(
            vertical: 14,
            horizontal: 4,
          ),

          decoration: BoxDecoration(
            color: selected
                ? AppColors.primary.withValues(alpha: 0.08)
                : AppColors.surface,

            borderRadius: BorderRadius.circular(14),

            border: Border.all(
              color: selected
                  ? AppColors.primary
                  : AppColors.border,

              width: selected ? 1.3 : 1,
            ),
          ),

          child: Column(
            mainAxisSize: MainAxisSize.min,

            children: [
              Icon(
                icon,
                size: 22,
                color: selected
                    ? AppColors.primary
                    : AppColors.secondary,
              ),

              const SizedBox(height: 8),

              Text(
                label,

                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: selected
                      ? AppColors.primary
                      : AppColors.secondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------- Reusable Input Field ----------------

  Widget signInField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required IconData icon,
    bool isPassword = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Text(
          label,

          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.secondary,
          ),
        ),

        const SizedBox(height: 8),

        TextFormField(
          controller: controller,

          obscureText: isPassword && hidePassword,

          autocorrect: !isPassword,
          enableSuggestions: !isPassword,

          keyboardType: isPassword
              ? TextInputType.visiblePassword
              : TextInputType.text,

          textInputAction: isPassword
              ? TextInputAction.done
              : TextInputAction.next,

          onFieldSubmitted: isPassword
              ? (_) => signIn()
              : null,

          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return isPassword
                  ? 'Enter your password'
                  : 'Enter your account ID or email';
            }

            return null;
          },

          style: const TextStyle(
            fontSize: 14,
            color: AppColors.text,
          ),

          decoration: InputDecoration(
            hintText: hint,

            hintStyle: const TextStyle(
              fontSize: 13,
              color: AppColors.secondary,
            ),

            prefixIcon: Icon(
              icon,
              size: 19,
              color: AppColors.secondary,
            ),

            suffixIcon: isPassword
                ? IconButton(
              onPressed: () {
                setState(() {
                  hidePassword = !hidePassword;
                });
              },

              icon: Icon(
                hidePassword
                    ? LucideIcons.eye
                    : LucideIcons.eyeOff,

                size: 19,
                color: AppColors.secondary,
              ),
            )
                : null,

            filled: true,
            fillColor: AppColors.surface,

            contentPadding:
            const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 16,
            ),

            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
            ),

            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),

              borderSide: const BorderSide(
                color: AppColors.border,
              ),
            ),

            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),

              borderSide: const BorderSide(
                color: AppColors.primary,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ---------------- Main UI ----------------

  @override
  Widget build(BuildContext context) {
    final keyboardHeight =
        MediaQuery.of(context).viewInsets.bottom;

    return Padding(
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
                        onPressed: () =>
                            Navigator.pop(context),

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
                      roleOption(
                        label: 'Customer',
                        icon: LucideIcons.userRound,
                      ),

                      const SizedBox(width: 10),

                      roleOption(
                        label: 'Barber',
                        icon: LucideIcons.store,
                      ),

                      const SizedBox(width: 10),

                      roleOption(
                        label: 'Admin',
                        icon: LucideIcons.shieldCheck,
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  signInField(
                    label: 'Account ID or email',
                    hint: 'Enter your ID or email',
                    controller: idController,
                    icon: LucideIcons.mail,
                  ),

                  const SizedBox(height: 18),

                  signInField(
                    label: 'Password',
                    hint: 'Enter your password',
                    controller: passwordController,
                    icon: LucideIcons.lock,
                    isPassword: true,
                  ),

                  const SizedBox(height: 26),

                  SizedBox(
                    width: double.infinity,
                    height: 50,

                    child: FilledButton(
                      onPressed: signIn,

                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,

                        shape: RoundedRectangleBorder(
                          borderRadius:
                          BorderRadius.circular(14),
                        ),
                      ),

                      child: const Text(
                        'Sign in',

                        style: TextStyle(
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
    );
  }
}