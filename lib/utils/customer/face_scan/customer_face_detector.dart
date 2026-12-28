// US19: Detect a single face on the device and estimate its shape.
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

import '../../../model/customer/face_scan/customer_face_scan_result.dart';
import 'customer_face_shape.dart';

class CustomerFaceScanException implements Exception {
  const CustomerFaceScanException(this.message);
  final String message;
}

// ML Kit detects face geometry. The shape itself is our simple proportion estimate.
Future<CustomerFaceShape> detectCustomerFaceShape(String photoPath) async {
  final image = InputImage.fromFilePath(photoPath);
  final detector = FaceDetector(options: FaceDetectorOptions(
    performanceMode: FaceDetectorMode.accurate,
  ));
  try {
    // First check all faces. Contour mode alone can return only the main face.
    final faces = await detector.processImage(image);
    if (faces.length != 1) {
      throw const CustomerFaceScanException(
        'Keep only your face in the photo and try again.',
      );
    }
    final face = faces.single;
    if (face.boundingBox.width < 180 || face.boundingBox.height < 180) {
      throw const CustomerFaceScanException('Move closer to the camera.');
    }
    // A turned or tilted face can distort its measured proportions.
    final angles = [face.headEulerAngleX, face.headEulerAngleY, face.headEulerAngleZ];
    if (angles.any((angle) => angle == null || angle.abs() > 16)) {
      throw const CustomerFaceScanException('Look straight at the camera and keep your head level.');
    }
  } finally {
    await detector.close();
  }

  // Request the outline only after the photo passes the first checks.
  final contourDetector = FaceDetector(options: FaceDetectorOptions(
    enableContours: true,
    performanceMode: FaceDetectorMode.accurate,
  ));
  try {
    final faces = await contourDetector.processImage(image);
    final points = faces.length == 1
        ? faces.single.contours[FaceContourType.face]?.points
        : null;
    if (points == null) {
      throw const CustomerFaceScanException('Your face outline is unclear. Try better lighting.');
    }
    try {
      return estimateFaceShape(points);
    } on FormatException {
      throw const CustomerFaceScanException('Your face outline is unclear. Try another photo.');
    }
  } finally {
    await contourDetector.close();
  }
}
