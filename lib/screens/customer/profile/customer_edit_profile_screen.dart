// Used by Customer · Profile · Edit Profile.
// Checks changes to personal details and the selected picture before saving.
// Edit the current user without changing the saved field names.
// Lets the signed-in customer edit their details and profile photo.
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../viewmodel/customer_image_view_model.dart';
import '../../../viewmodel/user_view_model.dart';
import '../../../constants/app_colors.dart';
import '../../../model/user_model.dart';
import '../../../utils/shared/app_validators.dart';
import '../../../widgets/shared/app_message.dart';
import '../../../widgets/shared/primary_button.dart';
import '../../../widgets/customer/navigation_and_layout/customer_page_header.dart';
import '../../../constants/customer_profile_constants.dart';
import '../../../widgets/customer/profile/customer_edit_profile_photo.dart';
import '../../../widgets/customer/profile/customer_edit_profile_fields.dart';
import '../../../widgets/customer/profile/customer_password_dialog.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({
    super.key,
    required this.user,
    required this.onBack,
    required this.onSaved,
  });

  final UserModel user;
  final VoidCallback onBack;
  final VoidCallback onSaved;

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
  bool isSaving = false;

  bool get isBusy => isSaving || isPickingPhoto ||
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
    // Ignore another action while the current request is running.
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
        // Use the shared AppMessage helper from app_message.dart.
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
      // The screen may have closed while waiting for an async request.
      if (!mounted) return;
      AppMessage.show(context, title: 'Unable to select photo',
          message: 'Please try again.', type: MessageType.error);
    } finally {
      if (mounted) setState(() => isPickingPhoto = false);
    }
  }

  // Opens the profile photo options.
  Future<void> changePhoto() async {
    if (isBusy) return;
    // Close the keyboard before starting the next action.
    FocusScope.of(context).unfocus();
    final action = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      // Reuse CustomerProfilePhotoSheet from customer_edit_profile_photo.dart.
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

  // Validates the form and uploads a new photo before saving.
  Future<void> saveChanges() async {
    if (isBusy) return;
    // Stop here if any form field fails validation.
    if (!(formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    if (widget.user.id != accountId) return;
    // Upload on Save so discarding the preview never uploads a photo.
    final image = pendingPhoto;
    if (image != null) {
      // Get ImageViewModel from customer_image_view_model.dart through Provider to call its actions.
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

    await saveProfile();
  }

  // Save profile details, but keep the current email until Firebase verifies
  // the new one. Navigation only closes this page after a successful save.
  Future<void> saveProfile() async {
    // Get UserViewModel from user_view_model.dart through Provider to call its actions.
    final vm = context.read<UserViewModel>();
    final user = vm.users;
    if (isBusy || user == null || user.id != accountId) return;
    final photo = selectedPhoto;
    if (photo != null && photo.lengthInBytes > customerProfilePhotoMaxBytes) {
      AppMessage.show(context, title: 'Photo too large',
          message: 'Please choose a smaller profile photo.', type: MessageType.error);
      return;
    }

    final email = emailController.text.trim();
    // Reuse UserModel from user_model.dart.
    final model = UserModel(
      id: user.id,
      firstName: firstNameController.text.trim(),
      lastName: lastNameController.text.trim(),
      contact: AppValidators.internationalPhone(phoneController.text),
      email: user.email,
      address: addressController.text.trim(),
      profilePhoto: photo,
      profilePhotoUrl: photoUrl,
      appointmentReminders: user.appointmentReminders,
      bookingChanges: user.bookingChanges,
      role: user.role,
      shopName: user.shopName,
    );

    setState(() => isSaving = true);
    bool emailChangeRequested = false;
    try {
      if (email.toLowerCase() != user.email.toLowerCase()) {
        final password = await askCurrentPassword(context);
        if (!mounted || password == null || vm.users?.id != accountId) return;
        final success = await vm.requestEmailChange(user.id, email, password);
        if (!mounted || vm.users?.id != accountId) return;
        if (!success) {
          AppMessage.show(context, title: 'Unable to change email',
              message: AppMessage.friendlyError(vm.error, currentPassword: true),
              type: MessageType.error);
          return;
        }
        emailChangeRequested = true;
      }

      final success = await vm.editProfile(user.id, model);
      if (!mounted || vm.users?.id != accountId) return;
      if (success) {
        AppMessage.show(context, title: 'Profile updated',
            message: emailChangeRequested
                ? 'Profile saved. Verify your new email, then sign in again.'
                : 'Your changes have been saved.',
            type: MessageType.success);
        widget.onSaved();
      } else {
        final error = AppMessage.friendlyError(vm.error);
        AppMessage.show(context, title: 'Unable to save profile',
            message: emailChangeRequested
                ? '$error Email verification was requested separately.' : error,
            type: MessageType.error);
      }
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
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

  // Checks for unsaved profile changes before leaving.
  // Check for unsaved changes before returning to Profile.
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
    // Watch ImageViewModel from customer_image_view_model.dart so the UI updates when its data changes.
    final uploading = context.watch<ImageViewModel>().loading;
    // Watch UserViewModel from user_view_model.dart so the UI updates when its data changes.
    final loading = context.watch<UserViewModel>().loading || isSaving || uploading;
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
                // Reuse CustomerPageHeader from customer_page_header.dart.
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
                // Reuse CustomerEditProfilePhotoCard from customer_edit_profile_photo.dart.
                CustomerEditProfilePhotoCard(
                  firstName: firstNameController.text, lastName: lastNameController.text,
                  selectedPhoto: selectedPhoto, photoUrl: photoUrl,
                  isPickingPhoto: isPickingPhoto,
                  onChangePhoto: isBusy ? null : changePhoto,
                ),
                const SizedBox(height: 26),
                // Reuse CustomerEditProfileFields from customer_edit_profile_fields.dart.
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
