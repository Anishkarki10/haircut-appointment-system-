// US #85: ask the admin why a booking is being cancelled to resolve a
// conflict. The customer and the salon both see this reason.
import 'package:flutter/material.dart';

import '../constants/admin_colors.dart';
import '../model/admin_booking.dart';

class AdminCancelBookingSheet extends StatefulWidget {
  const AdminCancelBookingSheet({super.key, required this.booking});

  final AdminBooking booking;

  // Common reasons the admin can pick and then edit.
  static const quickReasons = [
    'Another booking already has this time.',
    'The salon is closed on this day.',
    'This time is outside the salon\'s opening hours.',
    'No barber is available at this time.',
  ];

  // Returns the trimmed reason, or null when the admin cancels.
  static Future<String?> show(BuildContext context, {required AdminBooking booking}) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AdminColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => AdminCancelBookingSheet(booking: booking),
    );
  }

  @override
  State<AdminCancelBookingSheet> createState() => _AdminCancelBookingSheetState();
}

class _AdminCancelBookingSheetState extends State<AdminCancelBookingSheet> {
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
    if (text.length < AdminBooking.minCancelReason) return 'Tell the customer why it was cancelled';
    if (text.length > AdminBooking.maxCancelReason) {
      return 'Keep it under ${AdminBooking.maxCancelReason} characters';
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
                Text('Cancel ${widget.booking.customerName}\'s booking?',
                    style: TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w700, color: AdminColors.text)),
                const SizedBox(height: 6),
                Text(
                  '${widget.booking.shopName} · ${widget.booking.timeRange}. '
                  'The customer and the salon will see this reason.',
                  style: TextStyle(fontSize: 13, color: AdminColors.secondary),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final reason in AdminCancelBookingSheet.quickReasons)
                      ActionChip(
                        label: Text(reason, style: const TextStyle(fontSize: 12)),
                        backgroundColor: AdminColors.chartBackground,
                        side: BorderSide(color: AdminColors.border),
                        onPressed: () => pick(reason),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('cancel-reason'),
                  controller: reasonController,
                  validator: validate,
                  minLines: 3,
                  maxLines: 5,
                  maxLength: AdminBooking.maxCancelReason,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: 'Reason for cancelling',
                    filled: true,
                    fillColor: AdminColors.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: AdminColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: AdminColors.border),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text('Keep booking',
                            style: TextStyle(color: AdminColors.secondary)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: submit,
                        style: FilledButton.styleFrom(
                          backgroundColor: AdminColors.danger, foregroundColor: AdminColors.onDanger,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          minimumSize: const Size.fromHeight(46),
                        ),
                        child: const Text('Cancel booking'),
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
