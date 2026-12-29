// Used by Customer · Map and Location Picker.
// Keeps the map settings and attribution together.
// Default map position, zoom limits and OpenStreetMap settings.
import 'package:latlong2/latlong.dart' show LatLng;

// Settings shared by the map and the location picker.
class CustomerMapConstants {
  // Use Kathmandu as the starting map position when no location is available.
  static const kathmandu = LatLng(27.7172, 85.3240);
  // Both customer map screens load their tiles from the same address.
  static const tileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const userAgent = 'com.example.haircut_appointment_booking_system';
  static const maxZoom = 19.0;
  // Keep the OpenStreetMap attribution link and label together.
  static const creditsUrl = 'https://www.openstreetmap.org/copyright';
  static const creditsLabel = '© OpenStreetMap contributors';
}