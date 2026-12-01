import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:image_picker/image_picker.dart';

import '../constants/app_colors.dart';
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
    required this.onBack,
    required this.onSave,
  });

  final String firstName;
  final String lastName;
  final String email;
  final String phoneNumber;
  final String address;

  final Uint8List? profilePhoto;

  final VoidCallback onBack;

  final void Function(
    String firstName,
    String lastName,
    String email,
    String phone,
    String address,
    Uint8List? profilePhoto,
  )
  onSave;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final formKey = GlobalKey<FormState>();

  final firstNameController = TextEditingController();
  final lastNameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();
  final addressController = TextEditingController();

  final ImagePicker imagePicker = ImagePicker();

  Uint8List? selectedPhoto;

  bool isPickingPhoto = false;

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

  // ---------------- Profile Initials ----------------

  String getInitials() {
    final first = firstNameController.text.trim();
    final last = lastNameController.text.trim();

    final initials =
        '${first.isNotEmpty ? first[0] : ''}'
        '${last.isNotEmpty ? last[0] : ''}';

    return initials.isEmpty ? '?' : initials.toUpperCase();
  }

  // ---------------- Select Photo From Device ----------------

  Future<void> pickProfilePhoto() async {
    if (isPickingPhoto) return;

    setState(() {
      isPickingPhoto = true;
    });

    try {
      final XFile? image = await imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
        requestFullMetadata: false,
      );

      // User cancelled image selection
      if (image == null) return;

      final Uint8List bytes = await image.readAsBytes();

      if (!mounted) return;

      if (bytes.isEmpty) {
        throw Exception('Selected image is empty');
      }

      // Preview the selected photo
      setState(() {
        selectedPhoto = bytes;
      });
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not select photo. Please try again.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isPickingPhoto = false;
        });
      }
    }
  }

  // ---------------- Photo Options ----------------

  Future<void> changePhoto() async {
    if (isPickingPhoto) return;

    FocusScope.of(context).unfocus();

    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,

      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),

      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),

            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                // Bottom sheet handle
                Center(
                  child: Container(
                    width: 36,
                    height: 4,

                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),

                const SizedBox(height: 22),

                const Text(
                  'Profile photo',

                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                    letterSpacing: -0.5,
                  ),
                ),

                const SizedBox(height: 8),

                const Text(
                  'Choose a photo from your device.',

                  style: TextStyle(fontSize: 13, color: AppColors.secondary),
                ),

                const SizedBox(height: 20),

                ListTile(
                  contentPadding: EdgeInsets.zero,

                  leading: const Icon(
                    LucideIcons.image,
                    size: 22,
                    color: AppColors.primary,
                  ),

                  title: const Text(
                    'Choose from gallery',

                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                  ),

                  trailing: const Icon(
                    LucideIcons.chevronRight,
                    size: 18,
                    color: AppColors.secondary,
                  ),

                  onTap: () {
                    Navigator.pop(sheetContext, 'gallery');
                  },
                ),

                if (selectedPhoto != null)
                  ListTile(
                    contentPadding: EdgeInsets.zero,

                    leading: const Icon(
                      LucideIcons.trash2,
                      color: AppColors.danger,
                      size: 22,
                    ),

                    title: const Text(
                      'Remove photo',

                      style: TextStyle(fontSize: 14, color: AppColors.danger),
                    ),

                    onTap: () {
                      Navigator.pop(sheetContext, 'remove');
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );

    if (!mounted || action == null) return;

    if (action == 'gallery') {
      await pickProfilePhoto();
    } else if (action == 'remove') {
      setState(() {
        selectedPhoto = null;
      });
    }
  }

  // ---------------- Save Changes ----------------

  void saveChanges() {
    if (isPickingPhoto) return;

    if (!(formKey.currentState?.validate() ?? false)) {
      return;
    }

    FocusScope.of(context).unfocus();

    widget.onSave(
      firstNameController.text.trim(),
      lastNameController.text.trim(),
      emailController.text.trim(),
      phoneController.text.trim(),
      addressController.text.trim(),
      selectedPhoto,
    );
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

            border: Border.all(color: AppColors.border),
          ),

          child: IconButton(
            onPressed: widget.onBack,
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

        border: Border.all(color: AppColors.border),
      ),

      child: Row(
        children: [
          // Tapping the avatar also opens the photo options
          GestureDetector(
            onTap: isPickingPhoto ? null : changePhoto,

            child: CircleAvatar(
              radius: 30,
              backgroundColor: AppColors.avatar,

              foregroundImage: selectedPhoto != null
                  ? MemoryImage(selectedPhoto!)
                  : null,

              child: Text(
                getInitials(),

                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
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
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.text,
                  ),
                ),

                SizedBox(height: 5),

                Text(
                  'Add a photo so your barber can recognise you.',

                  style: TextStyle(
                    fontSize: 11,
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
              onPressed: isPickingPhoto ? null : changePhoto,

              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.text,

                padding: const EdgeInsets.symmetric(horizontal: 12),

                minimumSize: const Size(64, 40),

                tapTargetSize: MaterialTapTargetSize.shrinkWrap,

                side: const BorderSide(color: AppColors.border),

                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),

              child: isPickingPhoto
                  ? const SizedBox(
                      width: 16,
                      height: 16,

                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    )
                  : const Text(
                      'Change',

                      style: TextStyle(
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
            hintText: 'First name',
            controller: firstNameController,
            icon: LucideIcons.userRound,

            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,

            validator: FieldValidators.requiredField,

            onChanged: (_) => setState(() {}),
          ),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: CustomTextField(
            label: 'Last name',
            hintText: 'Last name',
            controller: lastNameController,
            icon: LucideIcons.userRound,

            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,

            validator: FieldValidators.requiredField,

            onChanged: (_) => setState(() {}),
          ),
        ),
      ],
    );
  }

  // ---------------- Main UI ----------------

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,

      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),

        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,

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
                'Shops use these details for booking '
                'updates and appointment reminders.',

                style: TextStyle(
                  fontSize: 15,
                  color: AppColors.secondary,
                  height: 1.5,
                ),
              ),

              const SizedBox(height: 24),

              photoCard(),

              const SizedBox(height: 26),

              nameFields(),

              const SizedBox(height: 18),

              CustomTextField(
                label: 'Phone number',
                hintText: 'Enter your phone number',
                controller: phoneController,
                icon: LucideIcons.phone,

                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,

                validator: FieldValidators.phone,
              ),

              const SizedBox(height: 18),

              CustomTextField(
                label: 'Email',
                hintText: 'you@email.com',
                controller: emailController,
                icon: LucideIcons.mail,

                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,

                validator: FieldValidators.email,
              ),

              const SizedBox(height: 18),

              CustomTextField(
                label: 'Address (optional)',
                hintText: 'Enter your address',
                controller: addressController,
                icon: LucideIcons.mapPin,

                keyboardType: TextInputType.streetAddress,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,

                validator: (_) => null,

                onSubmitted: (_) => saveChanges(),
              ),

              const SizedBox(height: 26),

              PrimaryButton(
                label: 'Save changes',
                onPressed: isPickingPhoto ? null : saveChanges,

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
