// Used by Customer · Edit Profile.
// Tracks the profile photo upload and reports any failure.
// Manages the loading state and result of a profile photo upload.
import 'package:flutter/foundation.dart';

import '../repo/customer_image_repo.dart';

class ImageViewModel extends ChangeNotifier {
  ImageViewModel({required ImageRepo imageRepo}) : _imageRepo = imageRepo;

  final ImageRepo _imageRepo;
  bool loading = false;
  String? error;

  // Uploads the selected image through ImageRepo and exposes the result.
  Future<String?> uploadImage(String path) async {
    if (loading) return null;
    loading = true;
    error = null;
    notifyListeners();

    try {
      return await _imageRepo.uploadImage(path);
    } on StateError {
      error = 'Cloudinary is not configured for this build.';
    } catch (_) {
      error = 'Check your connection and try a JPG, PNG or WebP image.';
    } finally {
      loading = false;
      notifyListeners();
    }
    return null;
  }
}