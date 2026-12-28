// US19: Estimate a face shape from outline proportions, not a person's identity.
import 'dart:math';

import '../../../model/customer/face_scan/customer_face_scan_result.dart';

// Keep the rules separate from the camera so they can be unit tested.
CustomerFaceShape classifyFaceShape({
  required double length,
  required double width,
  required double forehead,
  required double jaw,
}) {
  if ([length, width, forehead, jaw].any((value) => !value.isFinite || value <= 0)) {
    throw const FormatException('Invalid face measurements');
  }

  final ratio = length / width;
  final foreheadRatio = forehead / width;
  final jawRatio = jaw / width;

  // Longer faces have a larger height-to-width ratio.
  if (ratio >= 1.55) return CustomerFaceShape.oblong;
  if (ratio <= 1.4 && jawRatio >= 0.82) return CustomerFaceShape.square;
  if (foreheadRatio >= 0.82 && forehead >= jaw * 1.18) {
    return CustomerFaceShape.heart;
  }
  if (foreheadRatio < 0.83 && jawRatio < 0.84 && ratio > 1.25) {
    return CustomerFaceShape.diamond;
  }
  if (ratio <= 1.28) return CustomerFaceShape.round;
  return CustomerFaceShape.oval;
}

// ML Kit supplies the outline points. Measure the face, forehead and jaw.
CustomerFaceShape estimateFaceShape(List<Point<int>> points) {
  if (points.length < 20) {
    throw const FormatException('Face outline is incomplete');
  }
  final xs = points.map((point) => point.x.toDouble());
  final ys = points.map((point) => point.y.toDouble());
  final top = ys.reduce(min);
  final length = ys.reduce(max) - top;
  final width = xs.reduce(max) - xs.reduce(min);

  // Use upper and lower bands of the contour rather than a single point.
  double bandWidth(double from, double to) {
    final band = points.where((point) =>
        point.y >= top + length * from && point.y <= top + length * to);
    if (band.length < 2) {
      throw const FormatException('Face outline is incomplete');
    }
    final positions = band.map((point) => point.x.toDouble());
    return positions.reduce(max) - positions.reduce(min);
  }

  return classifyFaceShape(
    length: length,
    width: width,
    forehead: bandWidth(0.15, 0.35),
    jaw: bandWidth(0.65, 0.85),
  );
}
