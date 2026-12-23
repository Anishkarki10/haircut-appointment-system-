import 'package:flutter/foundation.dart';

import '../../repo/customer/customer_image_repo.dart';

class ImageViewModel extends ChangeNotifier {
  ImageViewModel({required ImageRepo imageRepo}) : _imageRepo = imageRepo;

  final ImageRepo _imageRepo;
  bool loading = false;
  String? error;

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