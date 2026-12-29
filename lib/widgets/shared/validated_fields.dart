import 'package:flutter/material.dart';

import '../../constants/shared/app_palette.dart';
import '../../utils/shared/app_validators.dart';
import 'custom_text_field.dart';

// Shared field border.
OutlineInputBorder _fieldBorder(Color color) {
  return OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: color),
  );
}

// Shared decoration for light and dark mode.
InputDecoration _decoration(String hint, AppPalette colors) {
  return InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(
      fontSize: 14,
      color: colors.secondary,
    ),
    filled: true,
    fillColor: colors.surface,
    contentPadding: const EdgeInsets.symmetric(
      horizontal: 14,
      vertical: 15,
    ),
    border: _fieldBorder(colors.border),
    enabledBorder: _fieldBorder(colors.border),
    focusedBorder: _fieldBorder(colors.primary),
    errorBorder: _fieldBorder(colors.danger),
    focusedErrorBorder: _fieldBorder(colors.danger),
    errorMaxLines: 2,
  );
}

// Reusable Nepal phone number field.
class NepalPhoneField extends StatelessWidget {
  const NepalPhoneField({
    super.key,
    required this.controller,
    this.enabled = true,
    this.onChanged,
  });

  final TextEditingController controller;
  final bool enabled;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = AppPalette.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Phone number',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: colors.text,
          ),
        ),

        const SizedBox(height: 8),

        TextFormField(
          controller: controller,
          readOnly: !enabled,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
          autofillHints: const [
            AutofillHints.telephoneNumberNational,
          ],
          autocorrect: false,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: AppValidators.phone,
          onChanged: onChanged,

          style: TextStyle(
            fontSize: 14,
            color: colors.text,
          ),

          decoration: _decoration(
            '98XXXXXXXX',
            colors,
          ).copyWith(
            prefixIcon: Padding(
              padding: const EdgeInsets.only(
                left: 12,
                right: 10,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '🇳🇵 +977',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 1,
                    height: 24,
                    color: colors.border,
                  ),
                ],
              ),
            ),

            prefixIconConstraints:
            const BoxConstraints(minHeight: 48),

            helperText:
            'Enter your 10-digit Nepal mobile number',
          ),
        ),
      ],
    );
  }
}

// Reusable confirm password field.
class ConfirmPasswordField extends StatefulWidget {
  const ConfirmPasswordField({
    super.key,
    required this.controller,
    required this.passwordController,
    this.enabled = true,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final TextEditingController passwordController;
  final bool enabled;
  final ValueChanged<String>? onSubmitted;

  @override
  State<ConfirmPasswordField> createState() =>
      _ConfirmPasswordFieldState();
}

class _ConfirmPasswordFieldState
    extends State<ConfirmPasswordField> {
  bool hidden = true;

  final fieldKey = GlobalKey<FormFieldState<String>>();

  // Revalidate when the original password changes.
  void recheck() {
    if (widget.controller.text.isNotEmpty) {
      fieldKey.currentState?.validate();
    }
  }

  @override
  void initState() {
    super.initState();
    widget.passwordController.addListener(recheck);
  }

  @override
  void didUpdateWidget(
      covariant ConfirmPasswordField oldWidget,
      ) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.passwordController !=
        widget.passwordController) {
      oldWidget.passwordController.removeListener(recheck);
      widget.passwordController.addListener(recheck);
    }
  }

  @override
  void dispose() {
    widget.passwordController.removeListener(recheck);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppPalette.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Confirm password',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: colors.text,
          ),
        ),

        const SizedBox(height: 8),

        TextFormField(
          key: fieldKey,
          controller: widget.controller,
          readOnly: !widget.enabled,
          obscureText: hidden,
          autocorrect: false,
          enableSuggestions: false,
          keyboardType: TextInputType.visiblePassword,
          textInputAction: TextInputAction.done,
          autovalidateMode: AutovalidateMode.onUserInteraction,

          validator: (value) => AppValidators.confirmPassword(
            value,
            widget.passwordController.text,
          ),

          onFieldSubmitted: widget.onSubmitted,

          style: TextStyle(
            fontSize: 14,
            color: colors.text,
          ),

          decoration: _decoration(
            'Re-enter your password',
            colors,
          ).copyWith(
            prefixIcon: Icon(
              Icons.lock_outline,
              color: colors.secondary,
              size: 20,
            ),

            suffixIcon: IconButton(
              tooltip: hidden
                  ? 'Show password'
                  : 'Hide password',

              onPressed: !widget.enabled
                  ? null
                  : () => setState(() => hidden = !hidden),

              icon: Icon(
                hidden
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: colors.secondary,
                size: 20,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// Same name validation across customer forms.
class NameField extends StatelessWidget {
  const NameField({
    super.key,
    required this.label,
    required this.controller,
    this.icon = Icons.person_outline,
    this.hintText,
    this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final IconData icon;
  final String? hintText;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return CustomTextField(
      label: label,
      controller: controller,
      icon: icon,
      hintText: hintText,
      textCapitalization: TextCapitalization.words,
      validator: AppValidators.name,
      onChanged: onChanged,
    );
  }
}

// Reusable email field.
class EmailField extends StatelessWidget {
  const EmailField({
    super.key,
    required this.controller,
    this.icon = Icons.mail_outline,
    this.hintText = 'you@email.com',
    this.textInputAction = TextInputAction.next,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final IconData icon;
  final String? hintText;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return CustomTextField(
      label: 'Email',
      controller: controller,
      icon: icon,
      hintText: hintText,
      keyboardType: TextInputType.emailAddress,
      textInputAction: textInputAction,
      validator: AppValidators.email,
      onSubmitted: onSubmitted,
    );
  }
}

// Address remains optional.
class AddressField extends StatelessWidget {
  const AddressField({
    super.key,
    required this.controller,
    this.icon = Icons.location_on_outlined,
    this.hintText = 'Enter your address',
    this.textCapitalization = TextCapitalization.words,
    this.textInputAction = TextInputAction.next,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final IconData icon;
  final String? hintText;
  final TextCapitalization textCapitalization;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return CustomTextField(
      label: 'Address (optional)',
      controller: controller,
      icon: icon,
      hintText: hintText,
      keyboardType: TextInputType.streetAddress,
      textCapitalization: textCapitalization,
      textInputAction: textInputAction,
      validator: AppValidators.address,
      onSubmitted: onSubmitted,
    );
  }
}