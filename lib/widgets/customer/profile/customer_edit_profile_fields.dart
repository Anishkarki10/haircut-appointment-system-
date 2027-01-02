// Groups the name, contact, email and address fields used on Edit Profile.
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_images.dart';
import '../../shared/validated_fields.dart';

// Reuse the same validated name, email, phone and address fields as before.
class CustomerEditProfileFields extends StatelessWidget {
  const CustomerEditProfileFields({super.key, required this.firstNameController,
    required this.lastNameController, required this.emailController,
    required this.phoneController, required this.addressController,
    required this.hasGoogle, required this.enabled, required this.onNameChanged,
    required this.onSubmitted});
  final TextEditingController firstNameController, lastNameController;
  final TextEditingController emailController, phoneController, addressController;
  final bool hasGoogle, enabled;
  final ValueChanged<String> onNameChanged, onSubmitted;

  // Groups the first and last name fields.
  Widget _nameFields() {
    return LayoutBuilder(builder: (context, constraints) {
      // Reuse NameField from validated_fields.dart.
      final first = NameField(label: 'First name', controller: firstNameController,
          icon: LucideIcons.userRound, hintText: 'First name', onChanged: onNameChanged);
      final last = NameField(label: 'Last name', controller: lastNameController,
          icon: LucideIcons.userRound, hintText: 'Last name', onChanged: onNameChanged);
      if (constraints.maxWidth < 340 || MediaQuery.textScalerOf(context).scale(14) > 18) {
        return Column(children: [first, const SizedBox(height: 12), last]);
      }
      return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: first), const SizedBox(width: 12), Expanded(child: last),
      ]);
    });
  }

  Widget heading(String title) => Text(title, style: TextStyle(
    fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -0.3,
    color: AppColors.text,
  ));

  // Google manages this email. Show it in full without an editable field border.
  Widget googleEmail() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: AppColors.selected,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(children: [
        CircleAvatar(
          backgroundColor: Colors.white,
          radius: 16,
          child: Image.asset(AppImages.google, height: 18, width: 18),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Email managed by Google', style: TextStyle(
            fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.secondary,
          )),
          const SizedBox(height: 4),
          SelectableText(emailController.text, style: TextStyle(
            fontSize: 14, height: 1.35, color: AppColors.text,
          )),
        ])),
        const SizedBox(width: 8),
        Icon(Icons.lock_outline_rounded, size: 17, color: AppColors.secondary),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      heading('Personal details'),
      const SizedBox(height: 14),
      _nameFields(),
      Divider(height: 38, color: AppColors.border),
      heading('Contact details'),
      const SizedBox(height: 4),
      Text('Shops use these details for booking updates and reminders.',
        style: TextStyle(fontSize: 12, height: 1.45, color: AppColors.secondary),
      ),
      const SizedBox(height: 16),
      if (hasGoogle)
        googleEmail()
      else
        EmailField(controller: emailController, icon: LucideIcons.mail, hintText: null),
      const SizedBox(height: 16),
      // Keep the shared Nepal phone format and existing form validators.
      NepalPhoneField(controller: phoneController, enabled: enabled),
      const SizedBox(height: 16),
      AddressField(
        controller: addressController,
        icon: LucideIcons.mapPin,
        textInputAction: TextInputAction.done,
        onSubmitted: onSubmitted,
      ),
    ]);
  }
}