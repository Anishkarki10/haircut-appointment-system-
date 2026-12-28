// US21: Test the same nearby salon matching used before booking a suggested style.
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:haircut_appointment_booking_system/constants/customer/face_scan/customer_face_scan_styles.dart';
import 'package:haircut_appointment_booking_system/constants/shared/service_catalog.dart';
import 'package:haircut_appointment_booking_system/model/shared/shop_model.dart';
import 'package:haircut_appointment_booking_system/utils/customer/face_scan/customer_face_style_shops.dart';

void main() {
  const location = LatLng(27.72, 85.36);
  const styleService = CatalogService('custom_fade', 'Low Taper-Fade Haircut', 30, 450);

  ShopModel shop(String id, double latitude, List<String> services, {bool open = true}) =>
      ShopModel(
        placeId: id, name: id, address: 'Kathmandu',
        latitude: latitude, longitude: 85.36,
        services: services, acceptingClients: open,
        ownServices: const [styleService],
      );

  test('only confirmed style providers go in the exact match section', () {
    final matches = findCustomerStyleShops(
      style: taperFade,
      shops: [
        shop('general', 27.721, ['haircut']),
        shop('exact far', 27.73, ['custom_fade']),
        shop('exact near', 27.725, ['custom_fade', 'haircut']),
        shop('too far', 28.72, ['custom_fade']),
        shop('closed', 27.72, ['custom_fade'], open: false),
        shop('not offered', 27.722, ['hair_wash']),
      ],
      location: location,
      radius: 5,
    );
    expect(matches.map((match) => match.shop.placeId), ['exact near', 'exact far', 'general']);
    expect(matches.map((match) => match.exact), [true, true, false]);
    expect(matches.first.service.id, 'custom_fade');
    expect(matches.last.service.id, 'haircut');
  });

  test('no location means shops cannot be labelled nearby', () {
    expect(findCustomerStyleShops(
      style: taperFade,
      shops: [shop('general', 27.72, ['haircut'])],
      location: null,
      radius: 5,
    ), isEmpty);
  });
}
