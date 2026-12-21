import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:haircut_appointment_booking_system/utils/customer/customer_place_search.dart';
import 'package:haircut_appointment_booking_system/model/customer/customer_shop_model.dart';

void main() {
  ShopModel shop(String id, String name, String address) => ShopModel(
    placeId: id, name: name, address: address,
    latitude: 27.72, longitude: 85.36,
  );

  test('Case-insensitive matching works in the middle of a name', () {
    final studio = shop('1', 'Modern Barber Studio', 'Boudha');
    expect(matchesCustomerSearch(studio, 'BARBer'), isTrue);
    expect(matchesCustomerSearch(studio, 'dErN   BOU'), isTrue);
    expect(matchesCustomerSearch(studio, 'Thamel'), isFalse);
    expect(matchesCustomerSearch(studio, ''), isTrue);
  });

  test('Name matches rank above address-only matches', () {
    final address = shop('1', 'Modern Cuts', 'Studio Road');
    final name = shop('2', 'Studio Barber', 'Boudha');
    expect(findCustomerShops([address, name], 'studio').first.placeId, '2');
  });

  final payload = {
    'features': [
      {'geometry': {'coordinates': [85.36, 27.72]},
        'properties': {'name': 'Boudha', 'city': 'Kathmandu', 'country': 'Nepal'}},
      {'geometry': {'coordinates': [85.36, 27.72]},
        'properties': {'name': 'Boudha', 'city': 'Kathmandu', 'country': 'Nepal'}},
      {'geometry': {'coordinates': [85.36, 99]},
        'properties': {'name': 'Invalid location'}},
    ],
  };

  test('Parse coordinates in the correct order and remove duplicates', () {
    final result = CustomerPlaceSearch.parsePlaces(payload);
    expect(result.length, 1);
    expect(result.first.point.latitude, 27.72);
    expect(result.first.point.longitude, 85.36);
    expect(result.first.address, 'Kathmandu, Nepal');
  });

  test('Short queries do not call the API; repeat queries use cache', () async {
    var requests = 0;
    final service = CustomerPlaceSearch(apiKey: '', client: MockClient((request) async {
      requests++;
      expect(request.url.host, 'photon.komoot.io');
      expect(request.url.queryParameters['q'], 'boudha');
      return http.Response(jsonEncode(payload), 200);
    }));
    addTearDown(service.dispose);
    expect(await service.search('bo'), isEmpty);
    expect(requests, 0);
    expect((await service.search('BOUDHA')).first.name, 'Boudha');
    await service.search(' boudha ');
    expect(requests, 1);
  });

  test('Network service errors are surfaced rather than fake results', () async {
    final service = CustomerPlaceSearch(apiKey: '', client: MockClient((_) async =>
        http.Response('Unavailable', 429)));
    addTearDown(service.dispose);
    await expectLater(service.search('Thamel'), throwsStateError);
  });

  test('Geoapify uses Nepal bias and parses real result coordinates', () async {
    final service = CustomerPlaceSearch(apiKey: 'test-key', client: MockClient((request) async {
      expect(request.url.host, 'api.geoapify.com');
      expect(request.url.path, anyOf('/v1/geocode/autocomplete', '/v1/geocode/search'));
      expect(request.url.queryParameters['limit'], '20');
      expect(request.url.queryParameters['text'], 'sukedhara');
      expect(request.url.queryParameters['filter'], 'countrycode:np');
      expect(request.url.queryParameters['apiKey'], 'test-key');
      return http.Response(jsonEncode({'results': [
        {'name': 'Sukedhara', 'address_line2': 'Kathmandu, Nepal',
          'lat': 27.72576, 'lon': 85.34432},
        {'name': 'Invalid', 'lat': 99, 'lon': 85.0},
      ]}), 200);
    }));
    addTearDown(service.dispose);
    final results = await service.search('SUKEDHARA');
    expect(results.length, 1);
    expect(results.first.name, 'Sukedhara');
    expect(results.first.point.longitude, 85.34432);
  });

  test('Geoapify access errors never expose the API key', () async {
    final service = CustomerPlaceSearch(apiKey: 'test-key', client: MockClient((_) async =>
        http.Response('test-key', 403)));
    addTearDown(service.dispose);
    await expectLater(service.search('Sukedhara'), throwsA(isA<StateError>()
        .having((error) => error.message.toString(), 'message', contains('403'))
        .having((error) => error.message.toString(), 'safe message', isNot(contains('test-key')))));
  });

  test('Sparse autocomplete is supplemented and duplicate places are removed', () async {
    var requests = 0;
    final service = CustomerPlaceSearch(apiKey: 'test-key', client: MockClient((request) async {
      requests++;
      final isAutocomplete = request.url.path.endsWith('/autocomplete');
      final first = {'name': 'Sukedhara', 'lat': 27.72, 'lon': 85.34};
      return http.Response(jsonEncode({'results': [first, if (!isAutocomplete)
        {'name': 'Sukedhara Chowk', 'lat': 27.73, 'lon': 85.35}]}), 200);
    }));
    addTearDown(service.dispose);
    final results = await service.search('Sukedhara');
    expect(results.map((place) => place.name), ['Sukedhara', 'Sukedhara Chowk']);
    expect(requests, 2);
    await service.searchSubmitted('SUKEDHARA');
    expect(requests, 2); // The submitted result is already cached.
  });

  test('Submitted text uses full geocoding even before autocomplete', () async {
    final service = CustomerPlaceSearch(apiKey: 'test-key', client: MockClient((request) async {
      expect(request.url.path, '/v1/geocode/search');
      expect(request.url.queryParameters['text'], 'thamel');
      return http.Response(jsonEncode({'results': [
        {'name': 'Thamel', 'lat': 27.71, 'lon': 85.31},
      ]}), 200);
    }));
    addTearDown(service.dispose);
    final results = await service.searchSubmitted(' THAMEL ');
    expect(results.single.name, 'Thamel');
    expect(results.single.point.longitude, 85.31);
  });

}