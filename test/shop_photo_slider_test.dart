// US33: customers swipe through the salon's cover and extra photos.
import 'dart:typed_data';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/model/shared/shop_model.dart';
import 'package:haircut_appointment_booking_system/repo/shop_photo_repo.dart';
import 'package:haircut_appointment_booking_system/widgets/shared/shop_photo_slider.dart';

import 'barber_shop_gallery_screen_test.dart' show tinyPng;

void main() {
  late FakeFirebaseFirestore db;
  late ShopPhotoRepo repo;

  setUp(() async {
    db = FakeFirebaseFirestore();
    // The salon's own account saves the photos; the slider only reads them.
    repo = ShopPhotoRepo(firestore: db, auth: MockFirebaseAuth(signedIn: true,
        mockUser: MockUser(uid: 'b1', email: 'b1@x.com', isEmailVerified: true)));
    await db.collection('shops').doc('b1').set({'shopName': 'Salon One'});
  });

  ShopModel shop({Uint8List? cover}) => ShopModel(
        placeId: 'b1', name: 'Salon One', address: 'Boudha', latitude: 27.72, longitude: 85.36, shopPhoto: cover);

  Future<void> pumpSlider(WidgetTester tester, ShopModel s) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Padding(
      padding: const EdgeInsets.all(16),
      child: ShopPhotoSlider(shop: s, repo: repo, topRight: const Icon(Icons.favorite_border)),
    ))));
    await tester.pumpAndSettle();
  }

  testWidgets('cover and extra photos are slides with a counter', (tester) async {
    await repo.saveGalleryPhoto('1', tinyPng);
    await repo.saveGalleryPhoto('3', tinyPng);
    await pumpSlider(tester, shop(cover: tinyPng));

    expect(find.text('1/3'), findsOneWidget);
    expect(find.bySemanticsLabel('Salon photo 1 of 3. Open full screen'), findsOneWidget);
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);

    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('2/3'), findsOneWidget);
  });

  testWidgets('tapping a slide opens it full screen, where you can keep swiping', (tester) async {
    await repo.saveGalleryPhoto('1', tinyPng);
    await pumpSlider(tester, shop(cover: tinyPng));

    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1000);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Salon photo 2 of 2. Open full screen'));
    await tester.pumpAndSettle();

    expect(find.byType(ShopPhotoGalleryScreen), findsOneWidget);
    expect(find.text('2 of 2'), findsOneWidget);
    await tester.fling(find.byType(PageView).last, const Offset(400, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('1 of 2'), findsOneWidget);
  });

  testWidgets('a salon with only a cover shows one photo and no counter', (tester) async {
    await pumpSlider(tester, shop(cover: tinyPng));
    expect(find.bySemanticsLabel('Salon photo 1 of 1. Open full screen'), findsOneWidget);
    expect(find.text('1/1'), findsNothing);
  });

  testWidgets('extra photos still show when there is no cover', (tester) async {
    await repo.saveGalleryPhoto('2', tinyPng);
    await pumpSlider(tester, shop());
    expect(find.bySemanticsLabel('Salon photo 1 of 1. Open full screen'), findsOneWidget);
  });

  testWidgets('no photos at all shows the placeholder', (tester) async {
    await pumpSlider(tester, shop());
    expect(find.byType(PageView), findsNothing);
    expect(find.byIcon(Icons.content_cut), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('photos are tall on a phone but leave room on a short screen', (tester) async {
    double height() => tester.getSize(find.byType(ShopPhotoSlider)).height;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    tester.view.physicalSize = const Size(390, 844);
    await pumpSlider(tester, shop(cover: tinyPng));
    expect(height(), 300);

    tester.view.physicalSize = const Size(568, 320); // a small phone turned sideways
    await tester.pumpAndSettle();
    expect(height(), 144); // 45% of the screen
  });
}
