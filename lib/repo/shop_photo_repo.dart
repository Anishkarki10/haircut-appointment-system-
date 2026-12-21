import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../model/customer/customer_shop_model.dart';

// Keep photo changes separate from the existing shop repository interface.
class ShopPhotoRepo {
  static const maxPhotoBytes = 160 * 1024;

  // Only work with the signed-in account's existing shop document.
  DocumentReference<Map<String, dynamic>> get shopDocument {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || !user.emailVerified) {
      throw StateError('Please sign in with a verified barber account.');
    }
    return FirebaseFirestore.instance.collection('shops').doc(user.uid);
  }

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
