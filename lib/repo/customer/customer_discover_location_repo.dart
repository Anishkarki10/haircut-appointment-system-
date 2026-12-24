import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart' show LatLng;

class CustomerDiscoverLocationRepo {
  // Only use a recent GPS reading if permission is still granted.
  Future<LatLng?> recentDeviceLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      final permission = await Geolocator.checkPermission();
      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        return null;
      }
      final position = await Geolocator.getLastKnownPosition()
          .timeout(const Duration(seconds: 2));
      if (position == null) return null;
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