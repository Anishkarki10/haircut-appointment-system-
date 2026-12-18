import 'package:flutter/material.dart';
import '../constants/barber_theme.dart';

class EditShopNameDialog extends StatefulWidget {
  final String currentName;

  const EditShopNameDialog({
    super.key,
    required this.currentName,
  });

  @override
  State<EditShopNameDialog> createState() =>
      _EditShopNameDialogState();
}

class _EditShopNameDialogState
    extends State<EditShopNameDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController(
      text: widget.currentName,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  String? _validateName(String? value) {
    final name = value?.trim() ?? '';

    if (name.isEmpty) {
      return 'Please enter a shop name';
    }

    if (name.runes.length > 100) {
      return 'Shop name cannot exceed 100 characters';
    }

    if (name == widget.currentName.trim()) {
      return 'Please enter a different name';
    }

    return null;
  }

  void _saveName() {
    if (_formKey.currentState?.validate() != true) {
      return;
    }

    FocusScope.of(context).unfocus();

    Navigator.of(context).pop(
      _nameController.text.trim(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      scrollable: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      title: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: BarberColors.mint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.storefront_outlined,
              color: BarberColors.greenDark,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Edit Shop Name',
              style: barberText(
                19,
                weight: FontWeight.w800,
                color: BarberColors.ink,
              ),
            ),
          ),
        ],
      ),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _nameController,
          autofocus: true,
          maxLength: 100,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          style: barberText(14),
          decoration: InputDecoration(
            labelText: 'Shop Name',
            hintText: 'Enter your shop name',
            filled: true,
            fillColor: BarberColors.paper,
            prefixIcon: const Icon(
              Icons.store_outlined,
              color: BarberColors.muted,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: BarberColors.line,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: BarberColors.green,
                width: 1.5,
              ),
            ),
          ),
          validator: _validateName,
          onFieldSubmitted: (_) => _saveName(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(
            foregroundColor: BarberColors.muted,
          ),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saveName,
          style: FilledButton.styleFrom(
            backgroundColor: BarberColors.green,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(
              horizontal: 24,
              vertical: 12,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text('Save Changes'),
        ),
      ],
    );
  }
}