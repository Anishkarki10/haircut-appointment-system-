// Used by Customer and barber · Discover, Map and Shop Profile.
// Loads published shops and updates public listing details.
import 'package:cloud_firestore/cloud_firestore.dart';

import '../constants/service_catalog.dart';
import '../model/user_model.dart';
import '../model/shop_model.dart';
import 'shop_repo.dart';

class ShopRepoImpl implements ShopRepo {
  final FirebaseFirestore db;

  ShopRepoImpl({FirebaseFirestore? firestore})
      : db = firestore ?? FirebaseFirestore.instance;

  // One document per barber, keyed by the barber's user id.
  late final CollectionReference<Map<String, dynamic>> collection =
  db.collection('shops');

  Map<String, dynamic> _profileFields(UserModel barber) => {
    'barberId': barber.id,
    'barberName': barber.name,
    'shopName': barber.shopName,
    'title': barber.title,
    'specialties': barber.specialties,
    'acceptingClients': barber.acceptingClients,
    'services': barber.services,
    // The barber's own prices, so customers see and pay the right amount.
    'prices': barber.prices,
    // The salon's own service times; removed when all are standard again.
    'durations': barber.durations.isEmpty ? FieldValue.delete() : barber.durations,
    // Only the salon's own services it offers now; the rules require this.
    'ownServices': ownServicesToMap([
      for (final s in barber.ownServices)
        if (barber.services.contains(s.id)) s,
    ]),
    'startingPrice': startingPriceFor(
      barber.services,
      barber.prices,
      barber.ownServices,
    ),
  };

  @override
  Future<List<ShopModel>> getShops() async {
    final data = await collection
        .where('acceptingClients', isEqualTo: true)
        .get(const GetOptions(source: Source.server));

    return [
      for (final doc in data.docs)
        ShopModel.fromFirestore(doc.id, doc.data()),
    ];
  }

  @override
  Future<ShopModel?> getMyShop(String barberId) async {
    final doc = await collection
        .doc(barberId)
        .get(const GetOptions(source: Source.server));

    final data = doc.data();

    return data == null
        ? null
        : ShopModel.fromFirestore(doc.id, data);
  }

  @override
  Future<void> saveMyShop(
      UserModel barber, {
        required String address,
        required double latitude,
        required double longitude,
      }) async {
    if (!barber.isBarber) {
      throw Exception('permission-denied');
    }

    // Never publish a missing or placeholder location.
    if (!isValidShopPoint(latitude, longitude)) {
      throw Exception('invalid-shop-location');
    }

    if (address.trim().isEmpty) {
      throw Exception('invalid-shop-address');
    }

    // Read the saved profile instead of an older copy from the UI.
    await db.runTransaction((transaction) async {
      final profile = await transaction.get(
        db.collection('users').doc(barber.id),
      );

      final saved = UserModel.fromMap(profile.data()!);

      if (!saved.isBarber || !saved.isApproved) {
        throw Exception('permission-denied');
      }

      final data = {
        ..._profileFields(saved),
        'address': address.trim(),
        'latitude': latitude,
        'longitude': longitude,
      };

      // Replace these fields while preserving other fields,
      // such as the shop photo.
      transaction.set(
        collection.doc(barber.id),
        data,
        SetOptions(mergeFields: data.keys.toList()),
      );
    });
  }

  // US75: Update the barber's shop name.
  @override
  Future<void> updateShopName(
      String barberId,
      String newName,
      ) async {
    final shopName = newName.trim();

    if (shopName.isEmpty) {
      throw Exception('invalid-shop-name');
    }

    final profileRef = db.collection('users').doc(barberId);
    final shopRef = collection.doc(barberId);

    await db.runTransaction((transaction) async {
      final profile = await transaction.get(profileRef);
      final listing = await transaction.get(shopRef);

      if (!profile.exists || profile.data() == null) {
        throw Exception('profile-not-found');
      }

      final saved = UserModel.fromMap(profile.data()!);

      if (!saved.isBarber || !saved.isApproved) {
        throw Exception('permission-denied');
      }

      // Update the barber's saved profile.
      transaction.update(profileRef, {
        'shopName': shopName,
      });

      // Update the public shop listing if it exists.
      if (listing.exists) {
        transaction.update(shopRef, {
          'shopName': shopName,
        });
      }
    });
  }

  // US96: Only the listing has the phone; the profile number stays private.
  @override
  Future<void> updateShopPhone(String barberId, String phone) async {
    final shopRef = collection.doc(barberId);
    final listing = await shopRef.get(const GetOptions(source: Source.server));
    if (!listing.exists) throw Exception('shop-not-published');

    await shopRef.update({
      'phone': phone.isEmpty ? FieldValue.delete() : phone,
    });
  }

  @override
  Future<void> syncProfile(UserModel barber) async {
    if (!barber.isBarber) return;

    // Always copy the latest saved profile and services.
    await db.runTransaction((transaction) async {
      final profile = await transaction.get(
        db.collection('users').doc(barber.id),
      );

      final listing = await transaction.get(
        collection.doc(barber.id),
      );

      // The barber has not published a location yet.
      if (!listing.exists) return;

      final saved = UserModel.fromMap(profile.data()!);

      if (!saved.isBarber || !saved.isApproved) {
        throw Exception('permission-denied');
      }

      transaction.update(
        collection.doc(barber.id),
        _profileFields(saved),
      );
    });
  }

  @override
  Future<void> deleteMyShop(String barberId) async {
    // US33: remove the extra photos too, so none are left behind.
    final batch = db.batch();
    for (final slot in ['1', '2', '3', '4', '5']) {
      batch.delete(collection.doc(barberId).collection('photos').doc(slot));
    }
    batch.delete(collection.doc(barberId));
    await batch.commit();
  }
}