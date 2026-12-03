import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../viewmodel/user_view_model.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../constants/app_colors.dart';
import '../widgets/app_message.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/primary_button.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({
    super.key,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phoneNumber,
    required this.address,
    required this.profilePhoto,
    this.saving = false,
    required this.onBack,
    required this.onSave,
  });

  final String firstName;
  final String lastName;
  final String email;
  final String phoneNumber;
  final String address;
  final Uint8List? profilePhoto;
  final bool saving;

  final VoidCallback onBack;

  final Future<void> Function(
      String firstName,
      String lastName,
      String email,
      String phone,
      String address,
      Uint8List? profilePhoto,
      ) onSave;

  @override
  State<EditProfileScreen> createState() =>
      _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final firstNameController = TextEditingController();
  final lastNameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();
  final addressController = TextEditingController();
  final ImagePicker imagePicker = ImagePicker();
  Uint8List? selectedPhoto;
  bool isPickingPhoto = false;

  bool get isBusy => widget.saving || isPickingPhoto || context.read<UserViewModel>().loading;

  final formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();

    firstNameController.text = widget.firstName;
    lastNameController.text = widget.lastName;
    emailController.text = widget.email;
    phoneController.text = widget.phoneNumber;
    addressController.text = widget.address;
    selectedPhoto = widget.profilePhoto;
  }

  @override
  void dispose() {
    firstNameController.dispose();
    lastNameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    addressController.dispose();

    super.dispose();
  }

  // ---------------- Actions ----------------

  String getInitials() {
    final first = firstNameController.text.trim();
    final last = lastNameController.text.trim();

    String initials = '';

    if (first.isNotEmpty) {
      initials += first[0];
    }

    if (last.isNotEmpty) {
      initials += last[0];
    }

    return initials.isEmpty
        ? '?'
        : initials.toUpperCase();
  }

  Future<void> pickProfilePhoto() async {
    if (isBusy) return;
    setState(() => isPickingPhoto = true);
    try {
      final image = await imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 70,
        requestFullMetadata: false,
      );
      if (image == null) return;
      final bytes = await image.readAsBytes();
      if (!mounted) return;
      if (bytes.isEmpty || bytes.lengthInBytes > 384 * 1024) {
        AppMessage.show(context, title: 'Photo not supported',
            message: 'Choose a valid photo smaller than 384 KiB.', type: MessageType.error);
        return;
      }
      setState(() => selectedPhoto = bytes);
    } catch (e) {
      if (!mounted) return;
      AppMessage.show(context, title: 'Unable to select photo',
          message: 'Please try again.', type: MessageType.error);
    } finally {
      if (mounted) setState(() => isPickingPhoto = false);
    }
  }

  Future<void> changePhoto() async {
    if (isBusy) return;
    FocusScope.of(context).unfocus();
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Profile photo', style: TextStyle(
                  fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.text)),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(LucideIcons.image, color: AppColors.primary),
                title: const Text('Choose from gallery'),
                onTap: () => Navigator.pop(sheetContext, 'gallery'),
              ),
              if (selectedPhoto != null)
                ListTile(
                  leading: const Icon(LucideIcons.trash2, color: AppColors.danger),
                  title: const Text('Remove photo', style: TextStyle(color: AppColors.danger)),
                  onTap: () => Navigator.pop(sheetContext, 'remove'),
                ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'remove') {
      setState(() => selectedPhoto = null);
    } else if (action == 'gallery') {
      await pickProfilePhoto();
    }
  }

  Future<void> saveChanges() async {
    if (isBusy) return;
    if (!(formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    await widget.onSave(
      firstNameController.text.trim(),
      lastNameController.text.trim(),
      emailController.text.trim(),
      phoneController.text.trim(),
      addressController.text.trim(),
      selectedPhoto,
    );
  }

  String? validateName(String? value) {
    final error = FieldValidators.requiredField(value);
    if (error != null) return error;
    return value!.trim().length > 80 ? 'Use at most 80 characters' : null;
  }

  // ---------------- Page Header ----------------

  Widget pageHeader() {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,

          decoration: BoxDecoration(
            color: AppColors.surface,
            shape: BoxShape.circle,

            border: Border.all(
              color: AppColors.border,
            ),
          ),

          child: IconButton(
            onPressed: isBusy ? null : widget.onBack,
            tooltip: 'Back',
            padding: EdgeInsets.zero,

            icon: const Icon(
              LucideIcons.arrowLeft,
              size: 20,
              color: AppColors.text,
            ),
          ),
        ),

        const Expanded(
          child: Text(
            'Edit profile',
            textAlign: TextAlign.center,

            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
              letterSpacing: -0.3,
            ),
          ),
        ),

        const SizedBox(width: 44),
      ],
    );
  }

  // ---------------- Profile Photo ----------------

  Widget photoCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),

        border: Border.all(
          color: AppColors.border,
        ),
      ),

      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: AppColors.avatar,
            foregroundImage: selectedPhoto == null ? null : MemoryImage(selectedPhoto!),

            child: Text(
              getInitials(),

              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),

          const SizedBox(width: 12),

          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  'Profile photo',

                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.text,
                    height: 1.3,
                  ),
                ),

                SizedBox(height: 4),

                Text(
                  'Add a photo so your barber can recognise you.',

                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                    color: AppColors.secondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 12),

          SizedBox(
            height: 40,

            child: OutlinedButton(
              onPressed: isBusy ? null : changePhoto,

              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.text,
                backgroundColor: AppColors.surface,

                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                ),

                minimumSize: const Size(64, 40),

                tapTargetSize:
                MaterialTapTargetSize.shrinkWrap,

                side: const BorderSide(
                  color: AppColors.border,
                ),

                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),

              child: Text(
                isPickingPhoto ? 'Loading...' : 'Change',

                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- Name Fields ----------------

  Widget nameFields() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Expanded(
          child: CustomTextField(
            label: 'First name',
            controller: firstNameController,
            icon: LucideIcons.userRound,
            hintText: 'First name',

            textCapitalization:
            TextCapitalization.words,

            validator: validateName,

            onChanged: (_) {
              setState(() {});
            },
          ),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: CustomTextField(
            label: 'Last name',
            controller: lastNameController,
            icon: LucideIcons.userRound,
            hintText: 'Last name',

            textCapitalization:
            TextCapitalization.words,

            validator: validateName,

            onChanged: (_) {
              setState(() {});
            },
          ),
        ),
      ],
    );
  }

  // ---------------- Main UI ----------------

  @override
  Widget build(BuildContext context) {
    final loading = context.watch<UserViewModel>().loading || widget.saving;
    return ColoredBox(
      color: AppColors.background,

      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          20, 20, 20, 32,
        ),

        keyboardDismissBehavior:
        ScrollViewKeyboardDismissBehavior.onDrag,

        child: Form(
          key: formKey,

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              pageHeader(),

              const SizedBox(height: 24),

              const Text(
                'Keep your details\ncurrent.',

                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 34,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                  letterSpacing: -0.8,
                  height: 1.06,
                ),
              ),

              const SizedBox(height: 12),

              const Text(
                'Shops use these details for booking updates and appointment reminders.',

                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 15,
                  fontWeight: FontWeight.w400,
                  color: AppColors.secondary,
                  height: 1.5,
                  letterSpacing: -0.1,
                ),
              ),

              const SizedBox(height: 24),

              photoCard(),

              const SizedBox(height: 26),

              // First name and Last name
              nameFields(),

              const SizedBox(height: 18),

              // Email
              if (context.watch<UserViewModel>().hasGoogle)
                TextFormField(
                  controller: emailController,
                  readOnly: true,
                  decoration: const InputDecoration(
                    labelText: 'Email (Google account)',
                    prefixIcon: Icon(LucideIcons.mail),
                    helperText: 'Managed by your Google-linked account',
                    border: OutlineInputBorder(),
                  ),
                )
              else CustomTextField(
                label: 'Email',
                controller: emailController,
                icon: LucideIcons.mail,

                keyboardType:
                TextInputType.emailAddress,

                validator: FieldValidators.email,
              ),

              const SizedBox(height: 18),

              // Phone number
              CustomTextField(
                label: 'Phone number',
                controller: phoneController,
                icon: LucideIcons.phone,

                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                validator: (value) => (value ?? '').trim().length > 30
                    ? 'Phone number is too long' : FieldValidators.phone(value),
              ),

              const SizedBox(height: 18),
              CustomTextField(
                label: 'Address (optional)',
                controller: addressController,
                icon: LucideIcons.mapPin,
                hintText: 'Enter your address',
                keyboardType: TextInputType.streetAddress,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                validator: (value) => (value ?? '').trim().length > 500
                    ? 'Use at most 500 characters' : null,
                onSubmitted: (_) => saveChanges(),
              ),
              const SizedBox(height: 26),

              // Save changes
              PrimaryButton(
                label: loading ? 'Saving changes...' : 'Save changes',
                onPressed: loading || isPickingPhoto ? null : saveChanges,
                height: 50,
                fontSize: 16,
                softShadow: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
