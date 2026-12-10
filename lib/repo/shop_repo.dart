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

  // Barbers: copy name/title/accepting/services changes to the listing, if one exists.
  Future<void> syncProfile(UserModel barber);

  // Barbers: take the listing off the customer map (also used before deleting
  // a barber account, so no abandoned shop is left behind).
  Future<void> deleteMyShop(String barberId);
}

/// True when the point is a real place the customer map can show: finite
/// numbers, inside the Web Mercator range, and not the 0,0 "no location"
/// placeholder. firestore.rules checks the same thing on the server.
bool isValidShopPoint(double latitude, double longitude) {
  return latitude.isFinite &&
      longitude.isFinite &&
      latitude.abs() <= 85.05112878 &&
      longitude.abs() <= 180 &&
      !(latitude == 0 && longitude == 0);
}
