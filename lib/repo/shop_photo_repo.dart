// Used by Barber and customer · Shop Photos and Shop Details.
// Manages the shop gallery separately from the main listing photo.
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../model/shop_model.dart';

// One extra shop photo in slot '1' to '5' (US33).
class ShopGalleryPhoto {
  const ShopGalleryPhoto({required this.slot, required this.bytes});
  final String slot;
  final Uint8List bytes;
}

// Keep photo changes separate from the existing shop repository interface.
class ShopPhotoRepo {
  ShopPhotoRepo({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore db;
  final FirebaseAuth _auth;

  static const maxPhotoBytes = 160 * 1024;
  // US33: extra photos besides the cover photo, in slots '1' to '5'.
  static const gallerySlots = ['1', '2', '3', '4', '5'];

  // Only work with the signed-in account's existing shop document.
  DocumentReference<Map<String, dynamic>> get shopDocument {
    final user = _auth.currentUser;
    if (user == null || !user.emailVerified) {
      throw StateError('Please sign in with a verified barber account.');
    }
    return db.collection('shops').doc(user.uid);
  }

  // Any salon's extra photos, in slot order. Damaged ones are skipped.
  Future<List<ShopGalleryPhoto>> getGallery(String shopId) async {
    final res = await db.collection('shops').doc(shopId).collection('photos').get();
    final photos = [
      for (final doc in res.docs)
        if (gallerySlots.contains(doc.id) && ShopModel.readShopPhoto(doc.data()['photo']) != null)
          ShopGalleryPhoto(slot: doc.id, bytes: ShopModel.readShopPhoto(doc.data()['photo'])!),
    ];
    photos.sort((a, b) => a.slot.compareTo(b.slot));
    return photos;
  }

  // Save one extra photo of the signed-in salon in [slot].
  Future<void> saveGalleryPhoto(String slot, Uint8List bytes) async {
    if (!gallerySlots.contains(slot)) throw StateError('You can add up to 5 more photos.');
    if (bytes.isEmpty || bytes.length > maxPhotoBytes) {
      throw StateError('Choose a smaller photo (maximum 160 KB after compression).');
    }
    await shopDocument.collection('photos').doc(slot).set({
      'photo': base64Encode(bytes),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteGalleryPhoto(String slot) => shopDocument.collection('photos').doc(slot).delete();

  Future<ShopModel?> getShop() async {
    final doc = await shopDocument.get();
    final data = doc.data();
    return data == null ? null : ShopModel.fromFirestore(doc.id, data);
  }

  // Update only the photo, never the shop location, services or price.
  // Firestore rules also require this account to be an approved barber.
  Future<void> savePhoto(Uint8List? bytes) async {
    if (bytes != null && (bytes.isEmpty || bytes.length > maxPhotoBytes)) {
      throw StateError('Choose a smaller photo (maximum 160 KB after compression).');
    }
    await shopDocument.update({
      'shopPhoto': bytes == null ? FieldValue.delete() : base64Encode(bytes),
    });
  }
}
