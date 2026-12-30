// Used by Customer · Edit Profile.
// Uploads the selected image and returns its saved location.
// Uploads a chosen profile photo and returns its image URL.
import 'package:haircut_appointment_booking_system/repo/customer_image_repo.dart';
import 'package:cloudinary_public/cloudinary_public.dart';

class ImageRepoImpl implements ImageRepo {
  final cloudinary = CloudinaryPublic(
    "ikehquoc", // Cloud name
    "KapalTime", // Unsigned upload preset
    cache: false,
  );

  // Uploads the selected image through ImageRepo and exposes the result.
  @override
  Future<String> uploadImage(String filePath) async {
    // Send the file to Cloudinary and use the returned URL for the user profile.
    final response = await cloudinary.uploadFile(
      CloudinaryFile.fromFile(
        filePath,
        resourceType: CloudinaryResourceType.Image,
        folder: "customers",
      ),
    );
    return response.secureUrl;
  }
}