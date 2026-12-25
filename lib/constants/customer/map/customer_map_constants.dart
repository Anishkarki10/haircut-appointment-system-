import 'package:latlong2/latlong.dart' show LatLng;

// Settings shared by the map and the location picker.
class CustomerMapConstants {
  static const kathmandu = LatLng(27.7172, 85.3240);
  static const tileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const userAgent = 'com.example.haircut_appointment_booking_system';
  static const maxZoom = 19.0;
  static const creditsUrl = 'https://www.openstreetmap.org/copyright';
  static const creditsLabel = '© OpenStreetMap contributors';
}