// Used by Customer and barber · Discover, Map and Shop Profile.
// Defines the requests for browsing and maintaining shop listings.
import '../model/user_model.dart';
import '../model/shop_model.dart';

/// Public barber shop listings shown to customers on Discover and the Map.
abstract class ShopRepo {
  // Customers: every shop that is accepting new clients.
  Future<List<ShopModel>> getShops();

  // Barbers: the signed-in barber's own listing, or null if not published.
  Future<ShopModel?> getMyShop(String barberId);

  // Barbers: publish or move the shop pin.
  Future<void> saveMyShop(
      UserModel barber, {
        required String address,
        required double latitude,
        required double longitude,
      });

  // Barbers: update their shop name.
  Future<void> updateShopName(
      String barberId,
      String newName,
      );

  // US96: Barbers: show [phone] (+977...) on the listing, or hide it with ''.
  Future<void> updateShopPhone(String barberId, String phone);

  // Barbers: copy name/title/accepting/services changes to the listing,
  // if one exists.
  Future<void> syncProfile(UserModel barber);

  // Barbers: take the listing off the customer map.
  Future<void> deleteMyShop(String barberId);
}

/// True when the point is a real place the customer map can show:
/// finite numbers, inside the Web Mercator range, and not the 0,0
/// "no location" placeholder.
bool isValidShopPoint(double latitude, double longitude) {
  return latitude.isFinite &&
      longitude.isFinite &&
      latitude.abs() <= 85.05112878 &&
      longitude.abs() <= 180 &&
      !(latitude == 0 && longitude == 0);
}