// Reuses the name, phone and address fields in authentication forms.
import 'package:flutter/material.dart';
import '../shared/validated_fields.dart';

// The same name and phone fields are used in registration and Google setup.
class AuthContactFields extends StatelessWidget {
  const AuthContactFields({
    super.key,
    required this.firstName,
    required this.lastName,
    required this.phone,
    this.enabled = true,
    this.sideBySide = false,
  });

  final TextEditingController firstName;
  final TextEditingController lastName;
  final TextEditingController phone;
  final bool enabled;
  final bool sideBySide;

  @override
  Widget build(BuildContext context) {
    // Reuse NameField from validated_fields.dart.
    final first = NameField(
      label: 'First name',
      controller: firstName,
      hintText: sideBySide ? 'First name' : null,
    );
    final last = NameField(
      label: 'Last name',
      controller: lastName,
      hintText: sideBySide ? 'Last name' : null,
    );

    return Column(
      children: [
        LayoutBuilder(builder: (context, constraints) {
          if (!sideBySide || constraints.maxWidth < 340 ||
              MediaQuery.textScalerOf(context).scale(14) > 18) {
            return Column(children: [
              first,
              SizedBox(height: sideBySide ? 12 : 16),
              last,
            ]);
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: first),
              const SizedBox(width: 10),
              Expanded(child: last),
            ],
          );
        }),
        const SizedBox(height: 16),
        // Reuse NepalPhoneField from validated_fields.dart.
        NepalPhoneField(controller: phone, enabled: enabled),
      ],
    );
  }
}