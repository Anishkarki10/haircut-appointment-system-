import 'package:flutter/material.dart';
import '../../utils/shared/app_validators.dart';
import '../shared/custom_text_field.dart';

class AuthSalonFields extends StatelessWidget {
  const AuthSalonFields({super.key, required this.shopName, required this.address});

  final TextEditingController shopName;
  final TextEditingController address;
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CustomTextField(
          label: 'Salon name',
          controller: shopName,
          icon: Icons.storefront_outlined,
          hintText: 'Enter your salon name',
          textCapitalization: TextCapitalization.words,
          validator: AppValidators.shopName,
        ),
        const SizedBox(height: 16),
        CustomTextField(
          key: const ValueKey('shopAddress'),
          label: 'Salon address',
          controller: address,
          icon: Icons.location_on_outlined,
          hintText: 'Enter your salon address',
          keyboardType: TextInputType.streetAddress,
          textCapitalization: TextCapitalization.words,
          validator: AppValidators.shopAddress,
        ),
      ],
    );
  }
}