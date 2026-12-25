// US33: customers see the salon's extra photos and can open one.
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/repo/shop_photo_repo.dart';
import 'package:haircut_appointment_booking_system/screens/customer/barber_details_and_photo/customer_shop_photo_screen.dart';
import 'package:haircut_appointment_booking_system/widgets/shared/shop_gallery_row.dart';

import 'barber_shop_gallery_screen_test.dart' show tinyPng;

void main() {
  late FakeFirebaseFirestore db;
  late ShopPhotoRepo repo;

  setUp(() async {
    db = FakeFirebaseFirestore();
    // The customer reads; the salon's own account saves the photos below.
    repo = ShopPhotoRepo(firestore: db, auth: MockFirebaseAuth(signedIn: true,
        mockUser: MockUser(uid: 'b1', email: 'b1@x.com', isEmailVerified: true)));
    await db.collection('shops').doc('b1').set({'shopName': 'Salon One'});
  });

  Future<void> pumpRow(WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Column(children: [
      const Text('Cover photo'),
      ShopGalleryRow(shopId: 'b1', repo: repo),
    ]))));
    await tester.pumpAndSettle();
  }

  testWidgets('photos show in a row and open full screen', (tester) async {
    await repo.saveGalleryPhoto('1', tinyPng);
    await repo.saveGalleryPhoto('4', tinyPng);
    await pumpRow(tester);
    expect(find.bySemanticsLabel('Salon photo 1 of 2. Open full screen'), findsOneWidget);
    expect(find.bySemanticsLabel('Salon photo 2 of 2. Open full screen'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Salon photo 2 of 2. Open full screen'));
    // The full-screen viewer keeps animating, so wait a fixed time.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(FullScreenShopPhoto), findsOneWidget);
  });

  testWidgets('a salon without extra photos shows nothing extra', (tester) async {
    await pumpRow(tester);
    expect(find.byType(ListView), findsNothing);
    expect(find.text('Cover photo'), findsOneWidget);
  });
}
