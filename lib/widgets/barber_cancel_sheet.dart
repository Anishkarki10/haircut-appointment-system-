// US37: ask the salon why it is cancelling a booking. The customer sees this
// reason on their appointment.
import 'package:flutter/material.dart';

import '../constants/barber_theme.dart';
import '../model/barber_booking_model.dart';
import 'barber_button.dart';

class BarberCancelSheet extends StatefulWidget {
  const BarberCancelSheet({super.key, required this.customerName});

  final String customerName;

  // Common reasons the owner can pick and then edit.
  static const quickReasons = [
    'The barber is ill today.',
    'The salon has to close that day.',
    'We are fully booked at that time.',
    'Please book a different service.',
  ];

  // Returns the trimmed reason, or null when the owner goes back.
  static Future<String?> show(BuildContext context, {required String customerName}) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => BarberCancelSheet(customerName: customerName),
    );
  }

  @override
  State<BarberCancelSheet> createState() => _BarberCancelSheetState();
}

class _BarberCancelSheetState extends State<BarberCancelSheet> {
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
    if (text.length < BarberBookingModel.minCancelReason) return 'Tell the customer why';
    if (text.length > BarberBookingModel.maxCancelReason) {
      return 'Keep it under ${BarberBookingModel.maxCancelReason} characters';
    }
    return null;
  }

  void submit() {
    if (!(formKey.currentState?.validate() ?? false)) return;
    Navigator.pop(context, reasonController.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.customerName.split(' ').first;
    return Padding(
      // Stay above the keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Cancel $name's booking?", style: barberText(18, weight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(
                  '$name will see this reason. The time becomes free for other customers.',
                  style: barberText(13, color: BarberColors.muted, height: 1.4),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final reason in BarberCancelSheet.quickReasons)
                      ActionChip(
                        label: Text(reason, style: barberText(12)),
                        backgroundColor: BarberColors.soft,
                        side: const BorderSide(color: BarberColors.line),
                        onPressed: () => pick(reason),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('cancel-reason'),
                  controller: reasonController,
                  validator: validate,
                  minLines: 2,
                  maxLines: 4,
                  maxLength: BarberBookingModel.maxCancelReason,
                  textCapitalization: TextCapitalization.sentences,
                  style: barberText(14),
                  decoration: InputDecoration(
                    hintText: 'Reason for cancelling',
                    filled: true,
                    fillColor: BarberColors.paper,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: BarberColors.line),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: BarberButton(
                        label: 'Keep booking',
                        variant: BarberButtonVariant.secondary,
                        expand: true,
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: BarberButton(
                        label: 'Cancel booking',
                        variant: BarberButtonVariant.danger,
                        expand: true,
                        onPressed: submit,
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
