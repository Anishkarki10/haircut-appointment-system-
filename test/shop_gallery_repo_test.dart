// US33: extra shop photos are saved in slots '1' to '5' under the listing.
import 'dart:typed_data';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/repo/shared/shop_repo_impl.dart';
import 'package:haircut_appointment_booking_system/repo/shop_photo_repo.dart';

void main() {
  late FakeFirebaseFirestore db;
  late ShopPhotoRepo repo;
  final small = Uint8List.fromList(List.filled(100, 7));

  setUp(() async {
    db = FakeFirebaseFirestore();
    repo = ShopPhotoRepo(firestore: db, auth: MockFirebaseAuth(signedIn: true,
        mockUser: MockUser(uid: 'b1', email: 'b1@x.com', isEmailVerified: true)));
    await db.collection('shops').doc('b1').set({'shopName': 'Salon One'});
  });

  test('photos are saved, listed in slot order and deleted', () async {
    await repo.saveGalleryPhoto('3', small);
    await repo.saveGalleryPhoto('1', small);
    expect((await repo.getGallery('b1')).map((p) => p.slot), ['1', '3']);
    expect((await repo.getGallery('b1')).first.bytes, small);
    await repo.deleteGalleryPhoto('1');
    expect((await repo.getGallery('b1')).map((p) => p.slot), ['3']);
  });

  test('a 6th slot and too-large photos are refused before saving', () async {
    expect(() => repo.saveGalleryPhoto('6', small), throwsStateError);
    expect(() => repo.saveGalleryPhoto('1', Uint8List(160 * 1024 + 1)), throwsStateError);
    expect(await repo.getGallery('b1'), isEmpty);
  });

  test('damaged or unknown photo documents are skipped', () async {
    final photos = db.collection('shops').doc('b1').collection('photos');
    await photos.doc('1').set({'photo': 'not base64 !!'});
    await photos.doc('extra').set({'photo': 'AAAA'});
    await repo.saveGalleryPhoto('2', small);
    expect((await repo.getGallery('b1')).map((p) => p.slot), ['2']);
  });

  test('deleting the listing removes its photos too', () async {
    await repo.saveGalleryPhoto('1', small);
    await repo.saveGalleryPhoto('5', small);
    await ShopRepoImpl(firestore: db).deleteMyShop('b1');
    expect((await db.collection('shops').doc('b1').get()).exists, isFalse);
    expect((await db.collection('shops').doc('b1').collection('photos').get()).docs, isEmpty);
  });
}
