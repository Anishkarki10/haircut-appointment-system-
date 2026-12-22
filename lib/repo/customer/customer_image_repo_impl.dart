import 'package:cloudinary_public/cloudinary_public.dart';

import 'customer_image_repo.dart';

class ImageRepoImpl implements ImageRepo {
  static const cloudName = String.fromEnvironment('CLOUDINARY_CLOUD_NAME');
  static const preset = 'KapalTime';

  final cloudinary = CloudinaryPublic(cloudName, preset, cache: false);

  @override
  Future<String> uploadImage(String filePath) async {
    if (cloudName.isEmpty || preset.isEmpty) {
      throw StateError('Missing Cloudinary configuration');
    }

    final response = await cloudinary.uploadFile(
      CloudinaryFile.fromFile(
        filePath,
        resourceType: CloudinaryResourceType.Image,
        folder: 'kapaltime/customers',
      ),
    );
    final url = response.secureUrl;
    if (!url.startsWith('https://res.cloudinary.com/$cloudName/image/upload/')) {
      throw const FormatException('Invalid Cloudinary image URL');
    }
    return url;
  }
}