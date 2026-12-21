import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/model/customer/customer_shop_model.dart';

ShopModel shop(List<String> services, {int? price, String? photo}) {
  return ShopModel.fromFirestore('barber1', {
    'shopName': 'Shop', 'address': 'Boudha', 'latitude': 27.72,
    'longitude': 85.36, 'services': services, 'startingPrice': price,
    'shopPhoto': photo,
  });
}

void main() {
  test('haircut display price does not change backend starting price', () {
    final result = shop(['haircut', 'hair_wash'], price: 200);
    expect(result.startingPrice, 200);
    expect(result.displayPrice, 500);
    expect(result.priceLabel, 'Haircut · Rs. 500');
  });
  test('fallback uses cheapest offered service when there is no haircut', () {
    expect(shop(['beard', 'hair_wash']).priceLabel, 'From Rs. 200');
  });
  test('no services does not invent a price', () {
    expect(shop([]).priceLabel, 'Services not listed');
  });
  test('stale stored price cannot replace an empty service list', () {
    expect(shop([], price: 500).priceLabel, 'Services not listed');
  });
  test('details and booking only use published catalog entries', () {
    expect(shop(['haircut', 'hair_wash', 'unknown']).offeredServices.map((s) => s.id), ['haircut', 'hair_wash']);
  });
  test('photo is optional and bad data does not break a listing', () {
    expect(shop([]).shopPhoto, isNull);
    expect(shop([], photo: '%%%').shopPhoto, isNull);
    expect(shop([], photo: base64Encode([1, 2, 3])).shopPhoto, [1, 2, 3]);
  });
}
