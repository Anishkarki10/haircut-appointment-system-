// Used by Customer · Edit Profile.
// Defines how the profile photo is uploaded.
// Lists the image upload action used by ImageViewModel.
abstract class ImageRepo {
  // Uploads the selected image through ImageRepo and exposes the result.
  Future<String> uploadImage(String filePath);
}
