import 'package:flutter/material.dart';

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
  late TextEditingController _nameController;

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

  void _saveName() {
    if (_formKey.currentState!.validate()) {
      Navigator.pop(
        context,
        _nameController.text.trim(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Shop Name'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _nameController,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Shop Name',
            border: OutlineInputBorder(),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Please enter a shop name';
            }

            if (value.trim() == widget.currentName.trim()) {
              return 'Please enter a different name';
            }

            return null;
          },
          onFieldSubmitted: (_) => _saveName(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _saveName,
          child: const Text('Save'),
        ),
      ],
    );
  }
}