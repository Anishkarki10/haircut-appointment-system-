import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../constants/app_colors.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/primary_button.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({
    super.key,
    required this.fullName,
    required this.email,
    required this.phoneNumber,
    required this.onBack,
    required this.onSave,
  });

  final String fullName;
  final String email;
  final String phoneNumber;

  final VoidCallback onBack;

  final void Function(
      String name,
      String email,
      String phone,
      ) onSave;

  @override
  State<EditProfileScreen> createState() =>
      _EditProfileScreenState();
}

class _EditProfileScreenState
    extends State<EditProfileScreen> {

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();

  final formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();

    nameController.text = widget.fullName;
    emailController.text = widget.email;
    phoneController.text = widget.phoneNumber;
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();

    super.dispose();
  }

  // ---------------- Actions ----------------

  String getInitials() {
    final name = nameController.text.trim();

    if (name.isEmpty) return '?';

    final words = name.split(RegExp(r'\s+'));

    if (words.length == 1) {
      return words.first[0].toUpperCase();
    }

    return (words.first[0] + words.last[0])
        .toUpperCase();
  }

  void changePhoto() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Change photo is coming soon'),
      ),
    );
  }

  void saveChanges() {
    if (!formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    widget.onSave(
      nameController.text.trim(),
      emailController.text.trim(),
      phoneController.text.trim(),
    );
  }

  // ---------------- Page Header ----------------

  Widget pageHeader() {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,

          decoration: BoxDecoration(
            color: AppColors.surface,
            shape: BoxShape.circle,

            border: Border.all(
              color: AppColors.border,
            ),
          ),

          child: IconButton(
            onPressed: widget.onBack,
            tooltip: 'Back',

            icon: const Icon(
              LucideIcons.arrowLeft,
              size: 20,
              color: AppColors.text,
            ),
          ),
        ),

        const Expanded(
          child: Text(
            'Edit profile',
            textAlign: TextAlign.center,

            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
              letterSpacing: 0,
            ),
          ),
        ),

        const SizedBox(width: 42),
      ],
    );
  }

  // ---------------- Profile Photo ----------------

  Widget photoCard() {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: AppColors.surface,

        borderRadius: BorderRadius.circular(18),

        border: Border.all(
          color: AppColors.border,
        ),
      ),

      child: Row(
        children: [
          CircleAvatar(
            radius: 29,
            backgroundColor: AppColors.avatar,

            child: Text(
              getInitials(),

              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
                letterSpacing: 0,
              ),
            ),
          ),

          const SizedBox(width: 12),

          const Expanded(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,

              children: [
                Text(
                  'Profile photo',

                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.text,
                    letterSpacing: 0,
                  ),
                ),

                SizedBox(height: 5),

                Text(
                  'Add a photo so your barber '
                      'can recognise you.',

                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w400,
                    color: AppColors.secondary,
                    height: 1.4,
                    letterSpacing: 0,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 12),

          SizedBox(
            height: 38,

            child: OutlinedButton(
              onPressed: changePhoto,

              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.text,
                backgroundColor: AppColors.surface,

                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                ),

                minimumSize: Size.zero,

                tapTargetSize:
                MaterialTapTargetSize.shrinkWrap,

                side: const BorderSide(
                  color: AppColors.border,
                ),

                shape: RoundedRectangleBorder(
                  borderRadius:
                  BorderRadius.circular(14),
                ),
              ),

              child: const Text(
                'Change',

                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- Main UI ----------------

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,

      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          20,
          20,
          20,
          32,
        ),

        keyboardDismissBehavior:
        ScrollViewKeyboardDismissBehavior.onDrag,

        child: Form(
          key: formKey,

          child: Column(
            crossAxisAlignment:
            CrossAxisAlignment.start,

            children: [
              pageHeader(),

              const SizedBox(height: 24),

              // Main heading
              const Text(
                'Keep your details\ncurrent.',

                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                  letterSpacing: -1.1,
                  height: 1.15,
                ),
              ),

              const SizedBox(height: 12),

              // Description
              const Text(
                'Shops use these details for booking '
                    'updates and appointment reminders.',

                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: AppColors.secondary,
                  height: 1.5,
                  letterSpacing: 0,
                ),
              ),

              const SizedBox(height: 24),

              // Photo section
              photoCard(),

              const SizedBox(height: 26),

              // Full name
              CustomTextField(
                label: 'Full name',
                controller: nameController,
                icon: LucideIcons.userRound,

                textCapitalization:
                TextCapitalization.words,

                validator:
                FieldValidators.requiredField,

                onChanged: (_) {
                  setState(() {});
                },
              ),

              const SizedBox(height: 18),

              // Email
              CustomTextField(
                label: 'Email',
                controller: emailController,
                icon: LucideIcons.mail,

                keyboardType:
                TextInputType.emailAddress,

                validator: FieldValidators.email,
              ),

              const SizedBox(height: 18),

              // Phone number
              CustomTextField(
                label: 'Phone number',
                controller: phoneController,
                icon: LucideIcons.phone,

                keyboardType: TextInputType.phone,

                textInputAction:
                TextInputAction.done,

                validator: FieldValidators.phone,

                onSubmitted: (_) => saveChanges(),
              ),

              const SizedBox(height: 26),

              // Save changes
              PrimaryButton(
                label: 'Save changes',
                onPressed: saveChanges,
                height: 48,
                softShadow: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}