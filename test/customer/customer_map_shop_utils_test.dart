// Tests the customer map shop utils behaviour and expected results.
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import 'package:haircut_appointment_booking_system/model/shared/shop_model.dart';
import 'package:haircut_appointment_booking_system/utils/customer/map/customer_map_shop_utils.dart';

void main() {
  final near = ShopModel(
    placeId: '1', name: 'Modern Barber', address: 'Boudha',
    latitude: 27.72, longitude: 85.36,
  );
  final far = ShopModel(
    placeId: '2', name: 'Classic Barber', address: 'Thamel',
    latitude: 27.72, longitude: 85.32,
  );
  final invalid = ShopModel(
    placeId: '3', name: 'New Barber', address: '',
    latitude: 0, longitude: 0,
  );

  test('map search skips shops without a location', () {
    // Check the result against what this test expects.
    expect(mapSearchableShops([near, far, invalid]), [near, far]);
    expect(mapMatchingShops([near, far, invalid], 'BOUDHA'), [near]);
  });

  test('map list only shows shops inside the current area', () {
    final bounds = LatLngBounds(
      const LatLng(27.70, 85.35), const LatLng(27.74, 85.38),
    );
    expect(mapVisibleShops([near, far], bounds, null), [near]);
  });

  test('map list shows the nearest shop first', () {
    const location = LatLng(27.72, 85.36);
    expect(mapVisibleShops([far, near], null, location), [near, far]);
  });
}