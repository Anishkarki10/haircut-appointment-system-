// US33: the salon adds, replaces and removes up to 5 more photos.
import 'dart:convert';
import 'dart:typed_data';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/repo/shop_photo_repo.dart';
import 'package:haircut_appointment_booking_system/screens/barber_shop_photo_screen.dart';

// A real 1x1 PNG, so Image.memory can show it.
final tinyPng = base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=');

void main() {
  late FakeFirebaseFirestore db;
  late ShopPhotoRepo repo;

  setUp(() async {
    db = FakeFirebaseFirestore();
    repo = ShopPhotoRepo(firestore: db, auth: MockFirebaseAuth(signedIn: true,
        mockUser: MockUser(uid: 'b1', email: 'b1@x.com', isEmailVerified: true)));
    await db.collection('shops').doc('b1').set({'shopName': 'Salon One', 'address': 'Boudha'});
  });

  Future<void> pumpScreen(WidgetTester tester, {Uint8List? picked, List<Uint8List>? many, List<int>? limits}) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: BarberShopPhotoScreen(
      repo: repo,
      pickImage: () async => picked,
      // Multi-select picker: remembers the limit it was given.
      pickImages: many == null ? null : (limit) async {
        limits?.add(limit);
        return many.take(limit).toList();
      },
    )));
    await tester.pumpAndSettle();
  }

  Future<List<String>> savedSlots() async =>
      [for (final d in (await db.collection('shops').doc('b1').collection('photos').get()).docs) d.id]..sort();

  testWidgets('adding photos fills the slots in order, up to 5', (tester) async {
    await pumpScreen(tester, picked: tinyPng);
    expect(find.text('0 of 5'), findsOneWidget);
    for (var i = 1; i <= 5; i++) {
      await tester.tap(find.bySemanticsLabel('Add a photo'));
      await tester.pumpAndSettle();
      expect(find.text('$i of 5'), findsOneWidget);
    }
    expect(await savedSlots(), ['1', '2', '3', '4', '5']);
    expect(find.bySemanticsLabel('Add a photo'), findsNothing); // all 5 used
    expect(tester.takeException(), isNull);
  });

  testWidgets('saved photos load, and one can be removed', (tester) async {
    await repo.saveGalleryPhoto('1', tinyPng);
    await repo.saveGalleryPhoto('2', tinyPng);
    await pumpScreen(tester, picked: tinyPng);
    expect(find.text('2 of 5'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Photo 1. Replace or remove'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove photo'));
    await tester.pumpAndSettle();
    expect(await savedSlots(), ['2']);
    expect(find.text('1 of 5'), findsOneWidget);
    expect(find.text('Photo removed'), findsOneWidget);
    // The freed slot '1' is used for the next photo.
    await tester.tap(find.bySemanticsLabel('Add a photo'));
    await tester.pumpAndSettle();
    expect(await savedSlots(), ['1', '2']);
  });

  testWidgets('closing the picker saves nothing', (tester) async {
    await pumpScreen(tester);
    await tester.tap(find.bySemanticsLabel('Add a photo'));
    await tester.pumpAndSettle();
    expect(await savedSlots(), isEmpty);
    expect(find.text('0 of 5'), findsOneWidget);
  });

  testWidgets('without a published salon there are no photo slots', (tester) async {
    await db.collection('shops').doc('b1').delete();
    await pumpScreen(tester, picked: tinyPng);
    expect(find.text('Publish your salon location first, then add a photo.'), findsOneWidget);
    expect(find.text('More photos'), findsNothing);
  });

  testWidgets('several photos picked at once fill the free slots', (tester) async {
    await repo.saveGalleryPhoto('2', tinyPng);
    final limits = <int>[];
    await pumpScreen(tester, many: [tinyPng, tinyPng, tinyPng], limits: limits);
    await tester.tap(find.bySemanticsLabel('Add a photo'));
    await tester.pumpAndSettle();
    expect(limits, [4]); // only the 4 free slots can be picked
    expect(await savedSlots(), ['1', '2', '3', '4']);
    expect(find.text('4 of 5'), findsOneWidget);
    expect(find.text('3 photos saved'), findsOneWidget);
  });

  testWidgets('picking more than fit saves only up to 5', (tester) async {
    await pumpScreen(tester, many: List.filled(7, tinyPng));
    await tester.tap(find.bySemanticsLabel('Add a photo'));
    await tester.pumpAndSettle();
    expect(await savedSlots(), ['1', '2', '3', '4', '5']);
    expect(find.bySemanticsLabel('Add a photo'), findsNothing);
  });
}
