// Groups the name, contact, email and address fields used on Edit Profile.
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:haircut_appointment_booking_system/widgets/shared/validated_fields.dart';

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

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      // First name and Last name
      _nameFields(),
      const SizedBox(height: 18),
      // Email
      if (hasGoogle)
        TextFormField(
          controller: emailController,
          readOnly: true,
          decoration: const InputDecoration(
            labelText: 'Email (Google account)',
            prefixIcon: Icon(LucideIcons.mail),
            helperText: 'Managed by your Google-linked account',
            border: OutlineInputBorder(),
          ),
        )
      else EmailField(
        controller: emailController,
        icon: LucideIcons.mail,
        hintText: null,
      ),
      const SizedBox(height: 18),
      // Phone number
      NepalPhoneField(controller: phoneController,
          enabled: enabled),
      const SizedBox(height: 18),
      // Reuse AddressField from validated_fields.dart.
      AddressField(
        controller: addressController,
        icon: LucideIcons.mapPin,
        textInputAction: TextInputAction.done,
        onSubmitted: onSubmitted,
      ),
    ],
  );
}
