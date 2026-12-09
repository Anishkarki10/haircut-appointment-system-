import '../model/user_model.dart';
import '../widgets/shop_model.dart';

/// Public barber shop listings shown to customers on Discover and the Map.
abstract class ShopRepo {
  // Customers: every shop that is accepting new clients.
  Future<List<ShopModel>> getShops();

  // Barbers: the signed-in barber's own listing, or null if not published.
  Future<ShopModel?> getMyShop(String barberId);

  // Barbers: publish or move the shop pin.
  Future<void> saveMyShop(UserModel barber, {
    required String address,
    required double latitude,
    required double longitude,
  });

  // Barbers: copy name/title/accepting changes to the listing, if one exists.
  Future<void> syncProfile(UserModel barber);
}
