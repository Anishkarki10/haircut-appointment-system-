import 'package:haircut_appointment_booking_system/repo/customer/customer_image_repo.dart';
import 'package:cloudinary_public/cloudinary_public.dart';

class ImageRepoImpl implements ImageRepo {
  final cloudinary = CloudinaryPublic(
    "ikehquoc", // Cloud name
    "KapalTime", // Unsigned upload preset
    cache: false,
  );

  @override
  Future<String> uploadImage(String filePath) async {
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