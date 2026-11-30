import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../constants/app_colors.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/primary_button.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({
    super.key,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phoneNumber,
    required this.onBack,
    required this.onSave,
  });

  final String firstName;
  final String lastName;
  final String email;
  final String phoneNumber;

  final VoidCallback onBack;

  final void Function(
      String firstName,
      String lastName,
      String email,
      String phone,
      ) onSave;

  @override
  State<EditProfileScreen> createState() =>
      _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final firstNameController = TextEditingController();
  final lastNameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();

  final formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();

    firstNameController.text = widget.firstName;
    lastNameController.text = widget.lastName;
    emailController.text = widget.email;
    phoneController.text = widget.phoneNumber;
  }

  @override
  void dispose() {
    firstNameController.dispose();
    lastNameController.dispose();
    emailController.dispose();
    phoneController.dispose();

    super.dispose();
  }

  // ---------------- Actions ----------------

  String getInitials() {
    final first = firstNameController.text.trim();
    final last = lastNameController.text.trim();

    String initials = '';

    if (first.isNotEmpty) {
      initials += first[0];
    }

    if (last.isNotEmpty) {
      initials += last[0];
    }

    return initials.isEmpty
        ? '?'
        : initials.toUpperCase();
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
      firstNameController.text.trim(),
      lastNameController.text.trim(),
      emailController.text.trim(),
      phoneController.text.trim(),
    );
  }

  // ---------------- Page Header ----------------

  Widget pageHeader() {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,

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
            padding: EdgeInsets.zero,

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
              fontFamily: 'Inter',
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
              letterSpacing: -0.3,
            ),
          ),
        ),

        const SizedBox(width: 44),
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
        borderRadius: BorderRadius.circular(20),

        border: Border.all(
          color: AppColors.border,
        ),
      ),

      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: AppColors.avatar,

            child: Text(
              getInitials(),

              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),

          const SizedBox(width: 12),

          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  'Profile photo',

                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.text,
                    height: 1.3,
                  ),
                ),

                SizedBox(height: 4),

                Text(
                  'Add a photo so your barber can recognise you.',

                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                    color: AppColors.secondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 12),

          SizedBox(
            height: 40,

            child: OutlinedButton(
              onPressed: changePhoto,

              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.text,
                backgroundColor: AppColors.surface,

                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                ),

                minimumSize: const Size(64, 40),

                tapTargetSize:
                MaterialTapTargetSize.shrinkWrap,

                side: const BorderSide(
                  color: AppColors.border,
                ),

                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),

              child: const Text(
                'Change',

                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- Name Fields ----------------

  Widget nameFields() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Expanded(
          child: CustomTextField(
            label: 'First name',
            controller: firstNameController,
            icon: LucideIcons.userRound,
            hintText: 'First name',

            textCapitalization:
            TextCapitalization.words,

            validator: FieldValidators.requiredField,

            onChanged: (_) {
              setState(() {});
            },
          ),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: CustomTextField(
            label: 'Last name',
            controller: lastNameController,
            icon: LucideIcons.userRound,
            hintText: 'Last name',

            textCapitalization:
            TextCapitalization.words,

            validator: FieldValidators.requiredField,

            onChanged: (_) {
              setState(() {});
            },
          ),
        ),
      ],
    );
  }

  // ---------------- Main UI ----------------

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,

      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          20, 20, 20, 32,
        ),

        keyboardDismissBehavior:
        ScrollViewKeyboardDismissBehavior.onDrag,

        child: Form(
          key: formKey,

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              pageHeader(),

              const SizedBox(height: 24),

              const Text(
                'Keep your details\ncurrent.',

                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 34,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                  letterSpacing: -0.8,
                  height: 1.06,
                ),
              ),

              const SizedBox(height: 12),

              const Text(
                'Shops use these details for booking updates and appointment reminders.',

                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 15,
                  fontWeight: FontWeight.w400,
                  color: AppColors.secondary,
                  height: 1.5,
                  letterSpacing: -0.1,
                ),
              ),

              const SizedBox(height: 24),

              photoCard(),

              const SizedBox(height: 26),

              // First name and Last name
              nameFields(),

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
                textInputAction: TextInputAction.done,

                validator: FieldValidators.phone,

                onSubmitted: (_) => saveChanges(),
              ),

              const SizedBox(height: 26),

              // Save changes
              PrimaryButton(
                label: 'Save changes',
                onPressed: saveChanges,
                height: 50,
                fontSize: 16,
                softShadow: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}