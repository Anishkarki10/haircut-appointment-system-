import 'package:cloud_firestore/cloud_firestore.dart';

import '../constants/service_catalog.dart';
import '../model/user_model.dart';
import '../widgets/shop_model.dart';
import 'shop_repo.dart';

class ShopRepoImpl implements ShopRepo {
  final db = FirebaseFirestore.instance;

  // One document per barber, keyed by the barber's user id.
  late final CollectionReference<Map<String, dynamic>> collection = db.collection('shops');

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
    'startingPrice': startingPriceFor(barber.services, barber.prices),
  };

  @override
  Future<List<ShopModel>> getShops() async {
    final data = await collection.where('acceptingClients', isEqualTo: true)
        .get(const GetOptions(source: Source.server));
    return [
      for (final doc in data.docs) ShopModel.fromFirestore(doc.id, doc.data()),
    ];
  }

  @override
  Future<ShopModel?> getMyShop(String barberId) async {
    final doc = await collection.doc(barberId).get(const GetOptions(source: Source.server));
    final data = doc.data();
    return data == null ? null : ShopModel.fromFirestore(doc.id, data);
  }

  @override
  Future<void> saveMyShop(UserModel barber, {
    required String address,
    required double latitude,
    required double longitude,
  }) async {
    if (!barber.isBarber) throw Exception('permission-denied');
    // Never publish a missing or placeholder location. Coordinates are stored
    // exactly as picked (no rounding) so the customer pin is precise.
    if (!isValidShopPoint(latitude, longitude)) throw Exception('invalid-shop-location');
    if (address.trim().isEmpty) throw Exception('invalid-shop-address');
    // Read the saved profile, not a potentially older copy from the UI.
    // The transaction also preserves any photo already in the shop document.
    await db.runTransaction((transaction) async {
      final profile = await transaction.get(db.collection('users').doc(barber.id));
      final saved = UserModel.fromMap(profile.data()!);
      if (!saved.isBarber || !saved.isApproved) throw Exception('permission-denied');
      final data = {
        ..._profileFields(saved),
        'address': address.trim(),
        'latitude': latitude,
        'longitude': longitude,
      };
      // mergeFields replaces these fields whole (so a removed price really
      // goes) and keeps every other field, such as the shop photo.
      transaction.set(collection.doc(barber.id), data, SetOptions(mergeFields: data.keys.toList()));
    });
  }

  @override
  Future<void> syncProfile(UserModel barber) async {
    if (!barber.isBarber) return;
    // Always copy the latest saved services and calculate the matching price.
    // A transaction prevents an older service selection overwriting a newer one.
    await db.runTransaction((transaction) async {
      final profile = await transaction.get(db.collection('users').doc(barber.id));
      final listing = await transaction.get(collection.doc(barber.id));
      if (!listing.exists) return; // The barber has not published a location yet.
      final saved = UserModel.fromMap(profile.data()!);
      if (!saved.isBarber || !saved.isApproved) throw Exception('permission-denied');
      transaction.update(collection.doc(barber.id), _profileFields(saved));
    });
  }

  @override
  Future<void> deleteMyShop(String barberId) => collection.doc(barberId).delete();
}
