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
      ) onSave;

  @override
  State<EditProfileScreen> createState() =>
      _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final formKey = GlobalKey<FormState>();

  // ---------------- Controllers ----------------

  final firstNameController = TextEditingController();
  final lastNameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();
  final addressController = TextEditingController();

  final ImagePicker imagePicker = ImagePicker();

  Uint8List? selectedPhoto;

  bool isPickingPhoto = false;

  // ---------------- Initial State ----------------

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

  // ---------------- Change Profile Photo ----------------

  Future<void> changePhoto() async {
    if (isPickingPhoto) return;

    FocusScope.of(context).unfocus();

    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,

      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),

      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),

            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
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

                const SizedBox(height: 20),

                const Text(
                  'Profile photo',

                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),

                const SizedBox(height: 16),

                // Choose image
                ListTile(
                  contentPadding: EdgeInsets.zero,

                  leading: const Icon(
                    LucideIcons.image,
                    color: AppColors.primary,
                    size: 21,
                  ),

                  title: const Text(
                    'Choose from gallery',
                  ),

                  onTap: () {
                    Navigator.pop(
                      sheetContext,
                      'gallery',
                    );
                  },
                ),

                // Remove existing image
                if (selectedPhoto != null)
                  ListTile(
                    contentPadding: EdgeInsets.zero,

                    leading: const Icon(
                      LucideIcons.trash2,
                      color: AppColors.danger,
                      size: 21,
                    ),

                    title: const Text(
                      'Remove photo',

                      style: TextStyle(
                        color: AppColors.danger,
                      ),
                    ),

                    onTap: () {
                      Navigator.pop(
                        sheetContext,
                        'remove',
                      );
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );

    if (!mounted || action == null) return;

    // Remove profile photo
    if (action == 'remove') {
      setState(() {
        selectedPhoto = null;
      });

      return;
    }

    setState(() {
      isPickingPhoto = true;
    });

    // Select profile photo
    try {
      final image = await imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (image == null) return;

      final bytes = await image.readAsBytes();

      if (!mounted) return;

      setState(() {
        selectedPhoto = bytes;
      });
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not select the photo. Please try again.',
          ),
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

  // ---------------- Save Changes ----------------

  void saveChanges() {
    if (isPickingPhoto) return;

    if (!formKey.currentState!.validate()) return;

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

            border: Border.all(
              color: AppColors.border,
            ),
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

  // ---------------- Profile Photo Card ----------------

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
          // Profile photo or initials
          CircleAvatar(
            radius: 30,
            backgroundColor: AppColors.avatar,

            foregroundImage: selectedPhoto != null
                ? MemoryImage(selectedPhoto!)
                : null,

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

          // Profile photo description
          const Expanded(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,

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
                  'Add a photo so your barber '
                      'can recognise you.',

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

          // Change photo button
          SizedBox(
            height: 40,

            child: OutlinedButton(
              onPressed: isPickingPhoto
                  ? null
                  : changePhoto,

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

  // ---------------- First and Last Name ----------------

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

            textInputAction:
            TextInputAction.next,

            validator: FieldValidators.requiredField,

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

            textInputAction:
            TextInputAction.next,

            validator: FieldValidators.requiredField,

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
    return ColoredBox(
      color: AppColors.background,

      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          20,
          20,
          20,
          32,
        ),

        keyboardDismissBehavior:
        ScrollViewKeyboardDismissBehavior.onDrag,

        child: Form(
          key: formKey,

          child: Column(
            crossAxisAlignment:
            CrossAxisAlignment.start,

            children: [
              // Page header
              pageHeader(),

              const SizedBox(height: 24),

              // Main heading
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

              // Description
              const Text(
                'Shops use these details for booking '
                    'updates and appointment reminders.',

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

              // Profile photo
              photoCard(),

              const SizedBox(height: 26),

              // First name and last name
              nameFields(),

              const SizedBox(height: 18),

              // Phone number
              CustomTextField(
                label: 'Phone number',
                hintText: 'Enter your phone number',
                controller: phoneController,
                icon: LucideIcons.phone,

                keyboardType: TextInputType.phone,

                textInputAction:
                TextInputAction.next,

                validator: FieldValidators.phone,
              ),

              const SizedBox(height: 18),

              // Email
              CustomTextField(
                label: 'Email',
                hintText: 'you@email.com',
                controller: emailController,
                icon: LucideIcons.mail,

                keyboardType:
                TextInputType.emailAddress,

                textInputAction:
                TextInputAction.next,

                validator: FieldValidators.email,
              ),

              const SizedBox(height: 18),

              // Address
              CustomTextField(
                label: 'Address (optional)',
                hintText: 'Enter your address',
                controller: addressController,
                icon: LucideIcons.mapPin,

                keyboardType:
                TextInputType.streetAddress,

                textCapitalization:
                TextCapitalization.words,

                textInputAction:
                TextInputAction.done,

                validator: (_) => null,

                onSubmitted: (_) => saveChanges(),
              ),

              const SizedBox(height: 26),

              // Save changes
              PrimaryButton(
                label: 'Save changes',

                onPressed: isPickingPhoto
                    ? null
                    : saveChanges,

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