// Edit the current user without changing the saved field names.
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../viewmodel/customer/customer_image_view_model.dart';
import '../../viewmodel/shared/user_view_model.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../constants/shared/app_colors.dart';
import '../../model/shared/user_model.dart';
import '../../utils/shared/app_validators.dart';
import '../../widgets/shared/validated_fields.dart';
import '../../widgets/shared/app_message.dart';
import '../../widgets/shared/primary_button.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({
    super.key,
    required this.user,
    this.saving = false,
    required this.onBack,
    required this.onSave,
  });

  final UserModel user;
  final bool saving;
  final VoidCallback onBack;
  final Future<void> Function(UserModel) onSave;

  @override
  State<EditProfileScreen> createState() =>
      EditProfileScreenState();
}

class EditProfileScreenState extends State<EditProfileScreen> {
  final firstNameController = TextEditingController();
  final lastNameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();
  final addressController = TextEditingController();
  final ImagePicker imagePicker = ImagePicker();
  Uint8List? selectedPhoto;
  String? photoUrl;
  XFile? pendingPhoto;
  late final String accountId;
  bool isPickingPhoto = false;

  bool get isBusy => widget.saving || isPickingPhoto ||
      context.read<ImageViewModel>().loading ||
      context.read<UserViewModel>().loading;

  final formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();

    // Fill the form with the current user details.
    firstNameController.text = widget.user.firstName;
    lastNameController.text = widget.user.lastName;
    emailController.text = widget.user.email;
    phoneController.text = AppValidators.nationalPhone(widget.user.contact);
    addressController.text = widget.user.address;
    accountId = widget.user.id;
    selectedPhoto = widget.user.profilePhoto;
    photoUrl = widget.user.profilePhotoUrl;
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

  // Actions
  String getInitials() {
    final first = firstNameController.text.trim();
    final last = lastNameController.text.trim();

    String initials = '';

    if (first.isNotEmpty) {
      initials += first.characters.first;
    }

    if (last.isNotEmpty) {
      initials += last.characters.first;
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
      if (image == null || !mounted || widget.user.id != accountId) return;
      final size = await image.length();
      if (!mounted || widget.user.id != accountId) return;
      if (size <= 0 || size > 384 * 1024) {
        AppMessage.show(context, title: 'Photo not supported',
            message: 'Choose a non-empty photo up to 384 KiB.', type: MessageType.error);
        return;
      }
      final bytes = await image.readAsBytes();
      if (!mounted || widget.user.id != accountId) return;
      if (bytes.isEmpty || bytes.lengthInBytes > 384 * 1024) {
        AppMessage.show(context, title: 'Photo not supported',
            message: 'Choose a non-empty photo up to 384 KiB.', type: MessageType.error);
        return;
      }
      setState(() {
        selectedPhoto = bytes;
        pendingPhoto = image;
        photoUrl = null;
      });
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
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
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
              if (selectedPhoto != null || photoUrl != null)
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
      setState(() {
        selectedPhoto = null;
        pendingPhoto = null;
        photoUrl = null;
      });
    } else if (action == 'gallery') {
      await pickProfilePhoto();
    }
  }

  Future<void> saveChanges() async {
    if (isBusy) return;
    if (!(formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    if (widget.user.id != accountId) return;
    // Upload on Save so discarding the preview never uploads a photo.
    final image = pendingPhoto;
    if (image != null) {
      final images = context.read<ImageViewModel>();
      final url = await images.uploadImage(image.path);
      if (!mounted || widget.user.id != accountId) return;
      if (url == null) {
        AppMessage.show(
          context,
          title: 'Unable to upload photo',
          message: images.error ?? 'Please try again.',
          type: MessageType.error,
        );
        return;
      }
      // Reuse this URL if saving the profile needs a retry.
      setState(() {
        photoUrl = url;
        selectedPhoto = null;
        pendingPhoto = null;
      });
    }

    // Send the edited details back as one user model.
    final model = UserModel(
      id: widget.user.id,
      firstName: firstNameController.text.trim(),
      lastName: lastNameController.text.trim(),
      contact: AppValidators.internationalPhone(phoneController.text),
      email: emailController.text.trim(),
      address: addressController.text.trim(),
      profilePhoto: selectedPhoto,
      profilePhotoUrl: photoUrl,
      appointmentReminders: widget.user.appointmentReminders,
      bookingChanges: widget.user.bookingChanges,
      // Editing a profile should not change the account type.
      role: widget.user.role,
      shopName: widget.user.shopName,
    );
    await widget.onSave(model);
  }

  bool get hasUnsavedChanges =>
      firstNameController.text.trim() != widget.user.firstName.trim() ||
          lastNameController.text.trim() != widget.user.lastName.trim() ||
          emailController.text.trim() != widget.user.email.trim() ||
          phoneController.text.trim() != AppValidators.nationalPhone(widget.user.contact) ||
          addressController.text.trim() != widget.user.address.trim() ||
          pendingPhoto != null ||
          photoUrl != widget.user.profilePhotoUrl ||
          !listEquals(selectedPhoto, widget.user.profilePhoto);

  bool _confirmingExit = false;

  Future<void> confirmBack() async {
    if (isBusy || _confirmingExit) return;
    if (!hasUnsavedChanges) {
      widget.onBack();
      return;
    }
    _confirmingExit = true;
    FocusScope.of(context).unfocus();
    try {
      final discard = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Discard changes?'),
          content: const Text('Your unsaved profile changes will be lost.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Keep editing'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Discard', style: TextStyle(color: AppColors.danger)),
            ),
          ],
        ),
      );
      if (mounted && discard == true && !isBusy) widget.onBack();
    } finally {
      _confirmingExit = false;
    }
  }

  // Page Header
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
            onPressed: isBusy ? null : confirmBack,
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

  // Profile Photo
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
            foregroundImage: photoUrl != null
                ? NetworkImage(photoUrl!)
                : selectedPhoto == null ? null : MemoryImage(selectedPhoto!),
            onForegroundImageError: photoUrl == null
                ? null : (error, stack) { /* Keep initials visible. */ },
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
                  'Saved photos can be viewed by anyone with the link.',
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

  // Name Fields
  Widget nameFields() {
    return LayoutBuilder(builder: (context, constraints) {
      final first = NameField(label: 'First name', controller: firstNameController,
          icon: LucideIcons.userRound, hintText: 'First name', onChanged: (_) => setState(() {}));
      final last = NameField(label: 'Last name', controller: lastNameController,
          icon: LucideIcons.userRound, hintText: 'Last name', onChanged: (_) => setState(() {}));
      if (constraints.maxWidth < 340 || MediaQuery.textScalerOf(context).scale(14) > 18) {
        return Column(children: [first, const SizedBox(height: 12), last]);
      }
      return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: first), const SizedBox(width: 12), Expanded(child: last),
      ]);
    });
  }

  // Main UI
  @override
  Widget build(BuildContext context) {
    final uploading = context.watch<ImageViewModel>().loading;
    final loading = context.watch<UserViewModel>().loading || widget.saving || uploading;
    return ColoredBox(
      color: AppColors.background,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          20, 20, 20, 32,
        ),
        keyboardDismissBehavior:
        ScrollViewKeyboardDismissBehavior.onDrag,
        child: AbsorbPointer(
          absorbing: loading,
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
                else EmailField(
                  controller: emailController,
                  icon: LucideIcons.mail,
                  hintText: null,
                ),
                const SizedBox(height: 18),
                // Phone number
                NepalPhoneField(controller: phoneController,
                    enabled: !loading && !isPickingPhoto),
                const SizedBox(height: 18),
                AddressField(
                  controller: addressController,
                  icon: LucideIcons.mapPin,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => saveChanges(),
                ),
                const SizedBox(height: 26),
                // Save changes
                PrimaryButton(
                  label: uploading ? 'Uploading photo...'
                      : loading ? 'Saving changes...' : 'Save changes',
                  onPressed: loading || isPickingPhoto ? null : saveChanges,
                  height: 50,
                  fontSize: 16,
                  softShadow: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}