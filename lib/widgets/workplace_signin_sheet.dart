import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import 'auth_layout.dart';
import 'role_card.dart';
import 'custom_text_field.dart';
import 'primary_button.dart';

class WorkspaceSignInSheet extends StatefulWidget {
  const WorkspaceSignInSheet({
    super.key,
    required this.initialRole,
    required this.onSuccess,
  });

  final String initialRole;

  final Function(
      String role,
      String idOrEmail,
      String password,
      ) onSuccess;

  @override
  State<WorkspaceSignInSheet> createState() =>
      _WorkspaceSignInSheetState();
}

class _WorkspaceSignInSheetState
    extends State<WorkspaceSignInSheet> {

  late String selectedRole;

  final idController = TextEditingController();
  final passwordController = TextEditingController();
  final formKey = GlobalKey<FormState>();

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

  // UI demo only
  void continueDemo() {
    if (!formKey.currentState!.validate()) return;

    final role = selectedRole;
    final id = idController.text.trim();
    final password = passwordController.text;

    Navigator.pop(context);

    widget.onSuccess(role, id, password);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        24 + MediaQuery.of(context).viewInsets.bottom,
      ),

      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),

      child: SafeArea(
        top: false,

        child: SingleChildScrollView(
          child: Form(
            key: formKey,

            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const CircleAvatar(
                      backgroundColor: AppColors.dangerLight,
                      child: Icon(
                        Icons.vpn_key_outlined,
                        color: AppColors.danger,
                      ),
                    ),

                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                const Text(
                  'SWITCH WORKSPACE',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.4,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  'Sign in as ${selectedRole.toLowerCase()}',
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 4),

                const Text(
                  'Enter the ID and password for this role.',
                  style: TextStyle(
                    color: AppColors.secondary,
                  ),
                ),

                const SizedBox(height: 18),

                Row(
                  children: [
                    for (int i = 0; i < AuthLayout.roles.length; i++) ...[
                      if (i > 0)
                        const SizedBox(width: 10),

                      RoleCard(
                        label: AuthLayout.roles[i],
                        icon: AuthLayout.roleIcons[i],
                        selected: selectedRole == AuthLayout.roles[i],

                        onTap: () {
                          setState(() {
                            selectedRole = AuthLayout.roles[i];
                          });
                        },
                      ),
                    ],
                  ],
                ),

                const SizedBox(height: 18),

                CustomTextField(
                  label: 'Account ID or email',
                  controller: idController,
                  icon: Icons.mail_outline,
                  hintText: 'Enter your ID',
                  validator: FieldValidators.requiredField,
                ),

                const SizedBox(height: 14),

                PasswordField(
                  controller: passwordController,
                  validator: FieldValidators.requiredField,
                  onSubmitted: (_) => continueDemo(),
                ),

                const SizedBox(height: 20),

                PrimaryButton(
                  label: 'Continue as ${selectedRole.toLowerCase()}',
                  onPressed: continueDemo,
                  icon: Icons.login,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}