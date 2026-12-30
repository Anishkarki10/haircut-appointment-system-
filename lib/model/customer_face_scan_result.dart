// Used by Customer · Face Scan.
// Keeps the last shape result and suggestions available for a later visit.
// US19, US55, US56: Keep the estimated face shape and local photo together.
import 'dart:convert';
import 'dart:typed_data';

enum CustomerFaceShape { oval, round, square, oblong, heart, diamond }

class CustomerFaceScanResult {
  const CustomerFaceScanResult({
    required this.shape,
    required this.photo,
    required this.scannedAt,
  });

  final CustomerFaceShape shape;
  final Uint8List photo;
  final DateTime scannedAt;

  String get shapeLabel => shape.name[0].toUpperCase() + shape.name.substring(1);

  // Save one record so the photo and result can also be deleted together.
  Map<String, dynamic> toJson() => {
    'shape': shape.name,
    'photo': base64Encode(photo),
    'scannedAt': scannedAt.toIso8601String(),
  };

  // Read a previous scan without opening the camera again.
  factory CustomerFaceScanResult.fromJson(Map<String, dynamic> json) {
    final photo = base64Decode(json['photo'] as String);
    if (photo.isEmpty) {
      throw const FormatException('Empty scan photo');
    }
    return CustomerFaceScanResult(
      shape: CustomerFaceShape.values.byName(json['shape'] as String),
      photo: photo,
      scannedAt: DateTime.parse(json['scannedAt'] as String),
    );
  }
}
