// Reuse the same field rules and styling across forms.
// Shares the validated name, email, phone, address and confirmation fields.
import 'package:flutter/material.dart';
import '../../constants/shared/app_colors.dart';
import '../../utils/shared/app_validators.dart';
import 'custom_text_field.dart';

OutlineInputBorder _fieldBorder(Color color) => OutlineInputBorder(
  borderRadius: BorderRadius.circular(14),
  borderSide: BorderSide(color: color),
);

InputDecoration _decoration(String hint) => InputDecoration(
  hintText: hint,
  hintStyle: const TextStyle(fontSize: 14, color: AppColors.secondary),
  filled: true,
  fillColor: AppColors.surface,
  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
  border: _fieldBorder(AppColors.border),
  enabledBorder: _fieldBorder(AppColors.border),
  focusedBorder: _fieldBorder(AppColors.primary),
  errorBorder: _fieldBorder(AppColors.danger),
  focusedErrorBorder: _fieldBorder(AppColors.danger),
  errorMaxLines: 2,
);

class NepalPhoneField extends StatelessWidget {
  const NepalPhoneField({super.key, required this.controller,
    this.enabled = true, this.onChanged});
  final TextEditingController controller;
  final bool enabled;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('Phone number', style: TextStyle(fontSize: 13,
          fontWeight: FontWeight.w600, color: AppColors.text)),
      const SizedBox(height: 8),
      TextFormField(
        controller: controller,
        readOnly: !enabled,
        keyboardType: TextInputType.phone,
        textInputAction: TextInputAction.next,
        autofillHints: const [AutofillHints.telephoneNumberNational],
        autocorrect: false,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        validator: AppValidators.phone,
        onChanged: onChanged,
        style: const TextStyle(fontSize: 14, color: AppColors.text),
        decoration: _decoration('98XXXXXXXX').copyWith(
          prefixIcon: Padding(
            padding: const EdgeInsets.only(left: 12, right: 10),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Text('🇳🇵 +977', style: TextStyle(fontSize: 14,
                  fontWeight: FontWeight.w600, color: AppColors.primary)),
              const SizedBox(width: 10),
              Container(width: 1, height: 24, color: AppColors.border),
            ]),
          ),
          prefixIconConstraints: const BoxConstraints(minHeight: 48),
          helperText: 'Enter your 10-digit Nepal mobile number',
        ),
      ),
    ],
  );
}

class ConfirmPasswordField extends StatefulWidget {
  const ConfirmPasswordField({super.key, required this.controller,
    required this.passwordController, this.enabled = true, this.onSubmitted});
  final TextEditingController controller;
  final TextEditingController passwordController;
  final bool enabled;
  final ValueChanged<String>? onSubmitted;

  @override
  State<ConfirmPasswordField> createState() => _ConfirmPasswordFieldState();
}

class _ConfirmPasswordFieldState extends State<ConfirmPasswordField> {
  bool hidden = true;
  final fieldKey = GlobalKey<FormFieldState<String>>();

  // Revalidates the confirmation when the original password changes.
  void recheck() {
    if (widget.controller.text.isNotEmpty) fieldKey.currentState?.validate();
  }

  @override
  void initState() {
    super.initState();
    // Set up the initial data or controller when this screen opens.
    widget.passwordController.addListener(recheck);
  }

  @override
  void didUpdateWidget(covariant ConfirmPasswordField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.passwordController != widget.passwordController) {
      oldWidget.passwordController.removeListener(recheck);
      widget.passwordController.addListener(recheck);
    }
  }

  @override
  void dispose() {
    // Release the controllers and listeners when this object is disposed.
    widget.passwordController.removeListener(recheck);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('Confirm password', style: TextStyle(fontSize: 13,
          fontWeight: FontWeight.w600, color: AppColors.text)),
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
        // Use the shared AppValidators helper from app_validators.dart.
        validator: (value) => AppValidators.confirmPassword(value, widget.passwordController.text),
        onFieldSubmitted: widget.onSubmitted,
        style: const TextStyle(fontSize: 14, color: AppColors.text),
        decoration: _decoration('Re-enter your password').copyWith(
          prefixIcon: const Icon(Icons.lock_outline, color: AppColors.secondary, size: 20),
          suffixIcon: IconButton(
            tooltip: hidden ? 'Show password' : 'Hide password',
            onPressed: !widget.enabled ? null : () => setState(() => hidden = !hidden),
            icon: Icon(hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                color: AppColors.secondary, size: 20),
          ),
        ),
      ),
    ],
  );
}

// Same name validation on registration, Google profile and edit profile.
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
    // Reuse CustomTextField from custom_text_field.dart.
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

// Keep email validation and keyboard type the same on every form.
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

// Address is optional on all customer forms.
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