// Edit the current user without changing the saved field names.
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../viewmodel/customer/customer_image_view_model.dart';
import '../../../viewmodel/shared/user_view_model.dart';
import '../../../constants/shared/app_colors.dart';
import '../../../model/shared/user_model.dart';
import '../../../utils/shared/app_validators.dart';
import '../../../widgets/shared/app_message.dart';
import '../../../widgets/shared/primary_button.dart';
import '../../../widgets/customer/navigation_and_layout/customer_page_header.dart';
import '../../../constants/customer/profile/customer_profile_constants.dart';
import '../../../widgets/customer/profile/customer_profile_photo_sheet.dart';
import '../../../widgets/customer/profile/customer_edit_profile_photo_card.dart';
import '../../../widgets/customer/profile/customer_edit_profile_fields.dart';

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
      if (size <= 0 || size > customerProfilePhotoMaxBytes) {
        AppMessage.show(context, title: 'Photo not supported',
            message: 'Choose a non-empty photo up to 384 KiB.', type: MessageType.error);
        return;
      }
      final bytes = await image.readAsBytes();
      if (!mounted || widget.user.id != accountId) return;
      if (bytes.isEmpty || bytes.lengthInBytes > customerProfilePhotoMaxBytes) {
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
      builder: (_) => CustomerProfilePhotoSheet(
        hasPhoto: selectedPhoto != null || photoUrl != null,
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

  // Main UI
  @override
  Widget build(BuildContext context) {
    final uploading = context.watch<ImageViewModel>().loading;
    final loading = context.watch<UserViewModel>().loading || widget.saving || uploading;
    return ColoredBox(
      color: AppColors.background,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          18, 14, 18, 32,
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
                CustomerPageHeader(
                  title: 'Edit profile',
                  showBack: true,
                  onBack: isBusy ? null : confirmBack,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Shops use these details for booking updates and appointment reminders.',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    color: AppColors.secondary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 18),
                CustomerEditProfilePhotoCard(
                  firstName: firstNameController.text, lastName: lastNameController.text,
                  selectedPhoto: selectedPhoto, photoUrl: photoUrl,
                  isPickingPhoto: isPickingPhoto,
                  onChangePhoto: isBusy ? null : changePhoto,
                ),
                const SizedBox(height: 26),
                CustomerEditProfileFields(
                  firstNameController: firstNameController,
                  lastNameController: lastNameController,
                  emailController: emailController,
                  phoneController: phoneController,
                  addressController: addressController,
                  hasGoogle: context.watch<UserViewModel>().hasGoogle,
                  enabled: !loading && !isPickingPhoto,
                  onNameChanged: (_) => setState(() {}),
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
