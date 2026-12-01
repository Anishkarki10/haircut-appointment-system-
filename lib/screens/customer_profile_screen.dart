import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../constants/app_colors.dart';

class CustomerProfileScreen extends StatelessWidget {
  const CustomerProfileScreen({
    super.key,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phoneNumber,
    required this.address,
    required this.profilePhoto,
    required this.onEditProfile,
    required this.appointmentReminders,
    required this.bookingChanges,
    required this.onRemindersChanged,
    required this.onBookingChangesChanged,
    required this.onSwitchWorkspace,
  });

  final String firstName;
  final String lastName;
  final String email;
  final String phoneNumber;
  final String address;

  final Uint8List? profilePhoto;

  final VoidCallback onEditProfile;
  final VoidCallback onSwitchWorkspace;

  final bool appointmentReminders;
  final bool bookingChanges;

  final ValueChanged<bool> onRemindersChanged;
  final ValueChanged<bool> onBookingChangesChanged;

  // ---------------- Customer Details ----------------

  String get fullName => '$firstName $lastName'.trim();

  String get initials {
    final first = firstName.trim();
    final last = lastName.trim();

    final result =
        '${first.isNotEmpty ? first[0] : ''}'
        '${last.isNotEmpty ? last[0] : ''}';

    return result.isEmpty ? '?' : result.toUpperCase();
  }

  // ---------------- Change Password ----------------

  Future<void> changePassword(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,

      builder: (_) => const _AccountPasswordDialog(
        isDeleting: false,
      ),
    );

    if (confirmed == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Password form submitted. Backend not connected yet.',
          ),
        ),
      );
    }
  }

  // ---------------- Delete Account ----------------

  Future<void> deleteAccount(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,

      builder: (_) => const _AccountPasswordDialog(
        isDeleting: true,
      ),
    );

    if (confirmed == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Deletion form submitted. No account was deleted.',
          ),
        ),
      );

      // LATER:
      // Verify current password using backend.
      // Delete account only after verification.
      // Clear login session and return to Login.
    }
  }

  // ---------------- Section Heading ----------------

  Widget sectionHeading(String title) {
    return Text(
      title,

      style: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: AppColors.text,
        letterSpacing: -0.4,
      ),
    );
  }

  // ---------------- Profile Card ----------------

  Widget profileCard() {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(20),

        border: Border.all(
          color: AppColors.border,
        ),
      ),

      child: Row(
        children: [
          // Profile photo or initials
          CircleAvatar(
            radius: 27,
            backgroundColor: AppColors.avatar,

            foregroundImage: profilePhoto != null
                ? MemoryImage(profilePhoto!)
                : null,

            child: Text(
              initials,

              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,

              children: [
                // Full name
                Text(
                  fullName,

                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.text,
                  ),
                ),

                const SizedBox(height: 5),

                // Email and phone
                Text(
                  '$email · $phoneNumber',

                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.secondary,
                    height: 1.4,
                  ),
                ),

                // Optional address
                if (address.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),

                  Row(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,

                    children: [
                      const Icon(
                        LucideIcons.mapPin,
                        size: 13,
                        color: AppColors.secondary,
                      ),

                      const SizedBox(width: 4),

                      Expanded(
                        child: Text(
                          address,

                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.secondary,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(width: 6),

          // Edit profile button
          TextButton(
            onPressed: onEditProfile,

            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,

              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
            ),

            child: const Text(
              'Edit',

              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- Notification Row ----------------

  Widget notificationRow({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            vertical: 16,
          ),

          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,

                  children: [
                    Text(
                      title,

                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.text,
                      ),
                    ),

                    const SizedBox(height: 6),

                    Text(
                      subtitle,

                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.secondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),

              Transform.scale(
                scale: 0.88,
                alignment: Alignment.centerRight,

                child: Switch(
                  value: value,
                  onChanged: onChanged,

                  activeThumbColor: Colors.white,
                  activeTrackColor: AppColors.primary,

                  inactiveThumbColor: Colors.white,
                  inactiveTrackColor: AppColors.disabled,

                  trackOutlineColor:
                  const WidgetStatePropertyAll(
                    Colors.transparent,
                  ),

                  materialTapTargetSize:
                  MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
        ),

        const Divider(
          height: 1,
          thickness: 1,
          color: AppColors.border,
        ),
      ],
    );
  }

  // ---------------- Reusable Account Row ----------------

  Widget accountRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool isDanger = false,
  }) {
    final color = isDanger
        ? AppColors.danger
        : AppColors.text;

    return Column(
      children: [
        InkWell(
          onTap: onTap,

          borderRadius: BorderRadius.circular(12),

          child: Padding(
            padding: const EdgeInsets.symmetric(
              vertical: 18,
            ),

            child: Row(
              children: [
                Icon(
                  icon,
                  size: 21,
                  color: color,
                ),

                const SizedBox(width: 14),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,

                    children: [
                      Text(
                        title,

                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: color,
                        ),
                      ),

                      const SizedBox(height: 6),

                      Text(
                        subtitle,

                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.secondary,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 8),

                Icon(
                  LucideIcons.chevronRight,
                  size: 17,
                  color: color,
                ),
              ],
            ),
          ),
        ),

        const Divider(
          height: 1,
          thickness: 1,
          color: AppColors.border,
        ),
      ],
    );
  }

  // ---------------- Main Profile UI ----------------

  @override
  Widget build(BuildContext context) {
    final bottomPadding =
        MediaQuery.paddingOf(context).bottom;

    return SingleChildScrollView(
      // Dynamic padding for floating glass navbar
      padding: EdgeInsets.fromLTRB(
        20,
        24,
        20,
        24 + bottomPadding,
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          const Text(
            'ACCOUNT',

            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
              letterSpacing: 1.6,
            ),
          ),

          const SizedBox(height: 10),

          const Text(
            'Your profile',

            style: TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
              letterSpacing: -1,
              height: 1.1,
            ),
          ),

          const SizedBox(height: 26),

          // Personal information
          profileCard(),

          const SizedBox(height: 30),

          // Notifications
          sectionHeading('Notifications'),

          const SizedBox(height: 16),

          notificationRow(
            title: 'Appointment reminders',
            subtitle: '24 hours before',
            value: appointmentReminders,
            onChanged: onRemindersChanged,
          ),

          notificationRow(
            title: 'Booking changes',
            subtitle: 'Confirmations and cancellations',
            value: bookingChanges,
            onChanged: onBookingChangesChanged,
          ),

          const SizedBox(height: 30),

          // Account settings
          sectionHeading('Account settings'),

          const SizedBox(height: 12),

          accountRow(
            icon: LucideIcons.lock,
            title: 'Change password',
            subtitle: 'Update your account password',
            onTap: () => changePassword(context),
          ),

          accountRow(
            icon: LucideIcons.trash2,
            title: 'Delete account',
            subtitle: 'Permanently remove your account',
            isDanger: true,
            onTap: () => deleteAccount(context),
          ),

          const SizedBox(height: 30),

          // Workspace
          sectionHeading('Workspace'),

          const SizedBox(height: 12),

          accountRow(
            icon: LucideIcons.arrowLeftRight,
            title: 'Switch workspace',
            subtitle: 'Choose Customer, Barber or Admin',
            onTap: onSwitchWorkspace,
          ),
        ],
      ),
    );
  }
}

// ======================================================
// Reusable Account Password Dialog
// ======================================================

class _AccountPasswordDialog extends StatefulWidget {
  const _AccountPasswordDialog({
    required this.isDeleting,
  });

  final bool isDeleting;

  @override
  State<_AccountPasswordDialog> createState() =>
      _AccountPasswordDialogState();
}

class _AccountPasswordDialogState
    extends State<_AccountPasswordDialog> {

  final formKey = GlobalKey<FormState>();

  final currentController = TextEditingController();
  final newController = TextEditingController();
  final confirmController = TextEditingController();

  bool hidePasswords = true;

  @override
  void dispose() {
    currentController.dispose();
    newController.dispose();
    confirmController.dispose();

    super.dispose();
  }

  // ---------------- Password Field ----------------

  Widget passwordField({
    required String label,
    required TextEditingController controller,
    required String? Function(String?) validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Text(
          label,

          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.secondary,
          ),
        ),

        const SizedBox(height: 8),

        TextFormField(
          controller: controller,
          obscureText: hidePasswords,

          autocorrect: false,
          enableSuggestions: false,

          keyboardType: TextInputType.visiblePassword,

          validator: validator,

          style: const TextStyle(
            fontSize: 14,
            color: AppColors.text,
          ),

          decoration: InputDecoration(
            hintText: 'Enter password',

            hintStyle: const TextStyle(
              fontSize: 13,
              color: AppColors.secondary,
            ),

            prefixIcon: const Icon(
              LucideIcons.lock,
              size: 18,
              color: AppColors.secondary,
            ),

            filled: true,
            fillColor: AppColors.surface,

            contentPadding:
            const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),

            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
            ),

            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),

              borderSide: const BorderSide(
                color: AppColors.border,
              ),
            ),

            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),

              borderSide: const BorderSide(
                color: AppColors.primary,
              ),
            ),

            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),

              borderSide: const BorderSide(
                color: AppColors.danger,
              ),
            ),

            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),

              borderSide: const BorderSide(
                color: AppColors.danger,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ---------------- Submit Action ----------------

  void submit() {
    if (!formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    // UI validation only.
    // Backend must verify the current password.

    Navigator.pop(context, true);
  }

  // ---------------- Dialog UI ----------------

  @override
  Widget build(BuildContext context) {
    final isDeleting = widget.isDeleting;

    final actionColor = isDeleting
        ? AppColors.danger
        : AppColors.primary;

    return AlertDialog(
      backgroundColor: AppColors.surface,
      scrollable: true,

      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),

      icon: Container(
        width: 54,
        height: 54,

        decoration: BoxDecoration(
          color: actionColor.withValues(alpha: 0.09),
          shape: BoxShape.circle,
        ),

        child: Icon(
          isDeleting
              ? LucideIcons.trash2
              : LucideIcons.lock,

          color: actionColor,
          size: 26,
        ),
      ),

      title: Text(
        isDeleting
            ? 'Delete account?'
            : 'Change password',

        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: AppColors.text,
          letterSpacing: -0.5,
        ),
      ),

      content: Form(
        key: formKey,

        child: Column(
          mainAxisSize: MainAxisSize.min,

          crossAxisAlignment:
          CrossAxisAlignment.start,

          children: [
            Text(
              isDeleting
                  ? 'Enter your current password to confirm. '
                  'Account deletion is permanent and cannot '
                  'be undone.'
                  : 'Keep your account secure by updating '
                  'your password.',

              style: const TextStyle(
                fontSize: 13,
                color: AppColors.secondary,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 24),

            // Current password
            passwordField(
              label: 'Current password',
              controller: currentController,

              validator: (value) {
                if (value == null ||
                    value.trim().isEmpty) {
                  return 'Enter your current password';
                }

                return null;
              },
            ),

            // Only displayed when changing password
            if (!isDeleting) ...[
              const SizedBox(height: 16),

              passwordField(
                label: 'New password',
                controller: newController,

                validator: (value) {
                  if (value == null ||
                      value.trim().isEmpty ||
                      value.length < 8) {
                    return 'Use at least 8 characters';
                  }

                  if (value == currentController.text) {
                    return 'Choose a different password';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 16),

              passwordField(
                label: 'Confirm new password',
                controller: confirmController,

                validator: (value) {
                  if (value == null ||
                      value.trim().isEmpty) {
                    return 'Confirm your new password';
                  }

                  if (value != newController.text) {
                    return 'Passwords do not match';
                  }

                  return null;
                },
              ),
            ],

            const SizedBox(height: 8),

            // Password visibility
            TextButton.icon(
              onPressed: () {
                setState(() {
                  hidePasswords = !hidePasswords;
                });
              },

              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
              ),

              icon: Icon(
                hidePasswords
                    ? LucideIcons.eye
                    : LucideIcons.eyeOff,

                size: 17,
              ),

              label: Text(
                hidePasswords
                    ? 'Show password'
                    : 'Hide password',
              ),
            ),
          ],
        ),
      ),

      actions: [
        TextButton(
          onPressed: () =>
              Navigator.pop(context, false),

          child: const Text(
            'Cancel',

            style: TextStyle(
              color: AppColors.secondary,
            ),
          ),
        ),

        FilledButton(
          onPressed: submit,

          style: FilledButton.styleFrom(
            backgroundColor: actionColor,
            foregroundColor: Colors.white,

            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),

          child: Text(
            isDeleting
                ? 'Delete account'
                : 'Update password',
          ),
        ),
      ],
    );
  }
}