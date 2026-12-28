// Requests the device location and calculates shop distances.
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../../model/shared/shop_model.dart';

// Keep the nearby radius in one place so it can be changed later.
const double nearbyRadiusKm = 10;

// Only request a foreground location. Nothing is saved to Firebase.
Future<LatLng> requestCustomerLocation() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw StateError('Turn on Location in your device settings and try again.');
  }

  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.deniedForever) {
    throw StateError('Allow location in app settings, then try again.');
  }
  if (permission != LocationPermission.whileInUse &&
      permission != LocationPermission.always) {
    throw StateError('Location permission was not granted. You can still browse shops.');
  }

  // Use a fresh reading, but don't leave the screen waiting forever.
  final position = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.high,
      timeLimit: Duration(seconds: 20),
    ),
  );
  return LatLng(position.latitude, position.longitude);
}

// Skip shops that have not saved a valid map location yet.
bool hasShopLocation(ShopModel shop) {
  return shop.latitude.isFinite &&
      shop.longitude.isFinite &&
      shop.latitude.abs() <= 85.05112878 &&
      shop.longitude.abs() <= 180 &&
      (shop.latitude != 0 || shop.longitude != 0);
}

// This is the straight-line distance, not driving or walking distance.
double? shopDistanceKm(LatLng? location, ShopModel shop) {
  if (location == null || !hasShopLocation(shop)) return null;
  return Geolocator.distanceBetween(
    location.latitude, location.longitude, shop.latitude, shop.longitude,
  ) / 1000;
}

// Formats the distance shown on the shop card.
String? shopDistanceLabel(LatLng? location, ShopModel shop) {
  final km = shopDistanceKm(location, shop);
  if (km == null) return null;
  if (km < 1) return '${(km * 1000).round()} m away';
  return '${km.toStringAsFixed(1)} km away';
}