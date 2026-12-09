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
        'startingPrice': startingPriceFor(barber.services),
      };

  @override
  Future<List<ShopModel>> getShops() async {
    final data = await collection.where('acceptingClients', isEqualTo: true).get();
    return [
      for (final doc in data.docs) ShopModel.fromFirestore(doc.id, doc.data()),
    ];
  }

  @override
  Future<ShopModel?> getMyShop(String barberId) async {
    final doc = await collection.doc(barberId).get();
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
    await collection.doc(barber.id).set({
      ..._profileFields(barber),
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
    });
  }

  @override
  Future<void> syncProfile(UserModel barber) async {
    if (!barber.isBarber) return;
    final doc = await collection.doc(barber.id).get();
    if (!doc.exists) return; // Not on the map yet.
    await collection.doc(barber.id).update(_profileFields(barber));
  }
}
