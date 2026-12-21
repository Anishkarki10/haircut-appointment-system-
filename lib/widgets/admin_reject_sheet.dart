// US #43: ask the admin why a salon is being rejected. The owner sees this
// reason when they try to log in, so it should say what to fix.
import 'package:flutter/material.dart';

import '../constants/admin_colors.dart';
import '../model/customer/customer_user_model.dart';

class AdminRejectSheet extends StatefulWidget {
  const AdminRejectSheet({super.key, required this.shopName});

  final String shopName;

  // Common reasons the admin can pick and then edit.
  static const quickReasons = [
    'Salon address is missing or incomplete.',
    'Contact number could not be verified.',
    'Salon name or details look incorrect.',
    'Profile photo is missing or unclear.',
  ];

  // Returns the trimmed reason, or null when the admin cancels.
  static Future<String?> show(BuildContext context, {required String shopName}) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AdminColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => AdminRejectSheet(shopName: shopName),
    );
  }

  @override
  State<AdminRejectSheet> createState() => _AdminRejectSheetState();
}

class _AdminRejectSheetState extends State<AdminRejectSheet> {
  final formKey = GlobalKey<FormState>();
  final reasonController = TextEditingController();

  @override
  void dispose() {
    reasonController.dispose();
    super.dispose();
  }

  void pick(String reason) {
    reasonController.text = reason;
    reasonController.selection = TextSelection.collapsed(offset: reason.length);
    formKey.currentState?.validate();
  }

  String? validate(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Tell the salon owner why it was rejected';
    if (text.length > UserModel.maxRejectionReason) {
      return 'Keep it under ${UserModel.maxRejectionReason} characters';
    }
    return null;
  }

  void submit() {
    if (!(formKey.currentState?.validate() ?? false)) return;
    Navigator.pop(context, reasonController.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Stay above the keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Reject ${widget.shopName}?',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w700, color: AdminColors.text)),
                const SizedBox(height: 6),
                const Text(
                  'The salon owner will see this reason when they try to log in.',
                  style: TextStyle(fontSize: 13, color: AdminColors.secondary),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final reason in AdminRejectSheet.quickReasons)
                      ActionChip(
                        label: Text(reason, style: const TextStyle(fontSize: 12)),
                        backgroundColor: AdminColors.chartBackground,
                        side: const BorderSide(color: AdminColors.border),
                        onPressed: () => pick(reason),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('rejection-reason'),
                  controller: reasonController,
                  validator: validate,
                  minLines: 3,
                  maxLines: 5,
                  maxLength: UserModel.maxRejectionReason,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: 'Reason for rejection',
                    filled: true,
                    fillColor: AdminColors.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AdminColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AdminColors.border),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel',
                            style: TextStyle(color: AdminColors.secondary)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: submit,
                        style: FilledButton.styleFrom(
                          backgroundColor: AdminColors.danger,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          minimumSize: const Size.fromHeight(46),
                        ),
                        child: const Text('Reject salon'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
