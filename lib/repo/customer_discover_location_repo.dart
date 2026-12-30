// Used by Customer · Discover and Map.
// Checks permission and reads a recent device location when available.
// Reads a recent location and opens the device location settings.
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart' show LatLng;

class CustomerDiscoverLocationRepo {
  // Only use a recent GPS reading if permission is still granted.
  Future<LatLng?> recentDeviceLocation() async {
    try {
      // Do not use the cached GPS result when location services are disabled.
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      // Check that the app already has permission before reading the last position.
      final permission = await Geolocator.checkPermission();
      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        return null;
      }
      final position = await Geolocator.getLastKnownPosition()
          .timeout(const Duration(seconds: 2));
      if (position == null) return null;
      // Reject an old or invalid cached location before showing nearby shops.
      final age = DateTime.now().difference(position.timestamp);
      if (age.isNegative || age > const Duration(minutes: 2) ||
          !position.accuracy.isFinite || position.accuracy < 0 ||
          position.accuracy > 1000 ||
          !position.latitude.isFinite || !position.longitude.isFinite ||
          position.latitude.abs() > 90 || position.longitude.abs() > 180 ||
          (position.latitude == 0 && position.longitude == 0)) {
        return null;
      }
      return LatLng(position.latitude, position.longitude);
    } catch (_) {
      // A missing device cache must not stop the fresh location request.
      return null;
    }
  }

  // Only open device settings when the customer chooses to do so.
  Future<void> openLocationSettings() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      await Geolocator.openLocationSettings();
    } else {
      await Geolocator.openAppSettings();
    }
  }

}