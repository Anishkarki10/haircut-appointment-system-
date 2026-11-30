import 'package:flutter/material.dart';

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

class _EditProfileScreenState extends State<EditProfileScreen> {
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

    return (words.first[0] + words.last[0]).toUpperCase();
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
            tooltip: 'Back',
            onPressed: widget.onBack,

            icon: const Icon(
              Icons.arrow_back,
              color: AppColors.text,
            ),
          ),
        ),

        const Expanded(
          child: Text(
            'Edit profile',
            textAlign: TextAlign.center,

            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.text,
            ),
          ),
        ),

        const SizedBox(width: 44),
      ],
    );
  }

  // ---------------- Photo Card ----------------

  Widget photoCard() {
    return Container(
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
            radius: 30,
            backgroundColor: AppColors.avatar,

            child: Text(
              getInitials(),

              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 15,
                fontWeight: FontWeight.bold,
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
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.text,
                  ),
                ),

                SizedBox(height: 5),

                Text(
                  'Add a photo so your barber can recognise you.',

                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.secondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          OutlinedButton(
            onPressed: changePhoto,

            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.text,

              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),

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
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- UI ----------------

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,

      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          20, 20, 20, 28,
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
                  color: AppColors.text,
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  height: 1.15,
                  letterSpacing: -0.8,
                ),
              ),

              const SizedBox(height: 12),

              const Text(
                'Shops use these details for booking updates and appointment reminders.',

                style: TextStyle(
                  color: AppColors.secondary,
                  fontSize: 15,
                  height: 1.5,
                ),
              ),

              const SizedBox(height: 24),

              photoCard(),

              const SizedBox(height: 26),

              CustomTextField(
                label: 'Full name',
                controller: nameController,
                icon: Icons.person_outline,
                textCapitalization: TextCapitalization.words,
                validator: FieldValidators.requiredField,
                onChanged: (_) => setState(() {}),
              ),

              const SizedBox(height: 16),

              CustomTextField(
                label: 'Email',
                controller: emailController,
                icon: Icons.mail_outline,
                keyboardType: TextInputType.emailAddress,
                validator: FieldValidators.email,
              ),

              const SizedBox(height: 16),

              CustomTextField(
                label: 'Phone number',
                controller: phoneController,
                icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.done,
                validator: FieldValidators.phone,
                onSubmitted: (_) => saveChanges(),
              ),

              const SizedBox(height: 26),

              PrimaryButton(
                label: 'Save changes',
                onPressed: saveChanges,
                height: 50,
              ),
            ],
          ),
        ),
      ),
    );
  }
}