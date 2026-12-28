// US19 and US20: Test the shape rules and suggestions without using a camera.
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/constants/customer/face_scan/customer_face_scan_styles.dart';
import 'package:haircut_appointment_booking_system/model/customer/face_scan/customer_face_scan_result.dart';
import 'package:haircut_appointment_booking_system/utils/customer/face_scan/customer_face_shape.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Keep width fixed so the relative forehead, jaw and length are easy to see.
  CustomerFaceShape shape(double length, double forehead, double jaw) =>
      classifyFaceShape(length: length, width: 100, forehead: forehead, jaw: jaw);

  test('estimates the six face shapes from example measurements', () {
    expect(shape(145, 90, 83), CustomerFaceShape.oval);
    expect(shape(120, 86, 77), CustomerFaceShape.round);
    expect(shape(130, 88, 86), CustomerFaceShape.square);
    expect(shape(165, 88, 78), CustomerFaceShape.oblong);
    expect(shape(136, 94, 66), CustomerFaceShape.heart);
    expect(shape(140, 77, 74), CustomerFaceShape.diamond);
  });

  test('rejects incomplete or invalid outlines', () {
    expect(() => estimateFaceShape(<Point<int>>[]), throwsFormatException);
    expect(() => classifyFaceShape(length: 120, width: 0, forehead: 80, jaw: 70),
        throwsFormatException);
  });

  // US20: Every shape has 3–5 different suggestions and a reason.
  test('each face shape has unique suggestions', () {
    for (final shape in CustomerFaceShape.values) {
      final styles = stylesForFaceShape(shape);
      expect(styles.length, inInclusiveRange(3, 5));
      expect(styles.map((style) => style.id).toSet().length, styles.length);
      expect(styles.every((style) => style.reason.isNotEmpty), isTrue);
    }
  });

  test('each hairstyle has a bundled example image', () async {
    for (final style in customerHaircutStyles) {
      final data = await rootBundle.load(style.imageAsset);
      expect(data.lengthInBytes, greaterThan(0));
    }
  });
}
