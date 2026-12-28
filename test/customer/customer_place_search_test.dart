// Tests the customer place search behaviour and expected results.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:haircut_appointment_booking_system/utils/customer/customer_place_search.dart';
import 'package:haircut_appointment_booking_system/model/shared/shop_model.dart';

ShopModel shop(String id, String name, String address) {
  return ShopModel(
    placeId: id,
    name: name,
    address: address,
    latitude: 27.72,
    longitude: 85.36,
  );
}

void main() {
  test('shop search ignores case and matches parts of words', () {
    final salon = shop('1', 'Modern Barber Studio', 'Boudha');

    // Check the result against what this test expects.
    expect(matchesCustomerSearch(salon, 'BARBer'), isTrue);
    expect(matchesCustomerSearch(salon, 'dErN   BOU'), isTrue);
    expect(matchesCustomerSearch(salon, 'Thamel'), isFalse);
    expect(matchesCustomerSearch(salon, ''), isTrue);
  });

  test('a shop name ranks above an address match', () {
    final address = shop('1', 'Modern Cuts', 'Studio Road');
    final name = shop('2', 'Studio Barber', 'Boudha');

    final results = findCustomerShops([address, name], 'studio');

    expect(results.first.placeId, '2');
  });

  const boudha = {
    'geometry': {'coordinates': [85.36, 27.72]},
    'properties': {'name': 'Boudha', 'city': 'Kathmandu', 'country': 'Nepal'},
  };

  test('Photon skips duplicate and invalid coordinates', () {
    const invalid = {
      'geometry': {'coordinates': [85.36, 99]},
      'properties': {'name': 'Invalid location'},
    };

    final places = CustomerPlaceSearch.parsePlaces({
      'features': [boudha, boudha, invalid],
    });

    expect(places.length, 1);
    expect(places.single.point.latitude, 27.72);
    expect(places.single.point.longitude, 85.36);
    expect(places.single.address, 'Kathmandu, Nepal');
  });

  // Each test supplies a local response and can inspect the requested URLs.
  final requests = <Uri>[];
  // Prepare the test data before running the checks.
  setUp(() {
    requests.clear();
  });

  CustomerPlaceSearch fakeSearch(
      Object data, {
        String key = 'test-key',
        int status = 200,
        Object? extra,
      }) {
    final client = MockClient((request) async {
      requests.add(request.url);
      final submitted = request.url.path.endsWith('/search');
      final response = submitted && extra != null ? extra : data;
      return http.Response(jsonEncode(response), status);
    });
    final service = CustomerPlaceSearch(apiKey: key, client: client);
    addTearDown(service.dispose);
    return service;
  }

  test('short queries are skipped and repeated searches use the cache', () async {
    final service = fakeSearch({'features': [boudha]}, key: '');

    expect(await service.search('bo'), isEmpty);
    expect(requests, isEmpty);

    final results = await service.search('BOUDHA');
    await service.search(' boudha ');

    expect(results.single.name, 'Boudha');
    expect(requests.length, 1);
    expect(requests.single.host, 'photon.komoot.io');
    expect(requests.single.queryParameters['q'], 'boudha');
  });

  test('submitting a Photon suggestion reuses the same lookup', () async {
    final service = fakeSearch({'features': [boudha]}, key: '');
    final results = await service.search('Boudha');
    results.clear();
    expect((await service.searchSubmitted('BOUDHA')).single.name, 'Boudha');
    expect(requests.length, 1);
  });

  test('ignore missing location placeholders and non-point shapes', () {
    expect(CustomerPlaceSearch.parseGeoapifyPlaces({
      'results': [{'name': 'Unknown', 'lat': 0, 'lon': 0}],
    }), isEmpty);
    expect(CustomerPlaceSearch.parsePlaces({
      'features': [
        {'geometry': {'coordinates': [0, 0]}, 'properties': {'name': 'Unknown'}},
        {'geometry': {'type': 'Polygon', 'coordinates': [85, 27]}, 'properties': {'name': 'Bad'}},
      ],
    }), isEmpty);
  });

  test('a request limit returns an error', () async {
    final service = fakeSearch('Unavailable', key: '', status: 429);

    await expectLater(service.search('Thamel'), throwsStateError);
  });

  const place = {'name': 'Sukedhara', 'lat': 27.72576, 'lon': 85.34432};

  test('Geoapify requests Nepal results and skips invalid places', () async {
    const invalid = {'name': 'Invalid', 'lat': 99, 'lon': 85.0};
    final service = fakeSearch({'results': [place, invalid]});

    final results = await service.search('SUKEDHARA');

    expect(requests.first.path, '/v1/geocode/autocomplete');
    for (final url in requests) {
      expect(url.host, 'api.geoapify.com');
      expect(url.queryParameters['limit'], '20');
      expect(url.queryParameters['text'], 'sukedhara');
      expect(url.queryParameters['filter'], 'countrycode:np');
      expect(url.queryParameters['apiKey'], 'test-key');
    }
    expect(results.single.name, 'Sukedhara');
    expect(results.single.point.longitude, 85.34432);
  });

  test('access errors show the status and hide the API key', () async {
    final service = fakeSearch('test-key', status: 403);

    try {
      await service.search('Sukedhara');
      fail('Expected an access error');
    } on StateError catch (error) {
      expect(error.message, contains('403'));
      expect(error.message, isNot(contains('test-key')));
    }
  });

  test('extra suggestions are merged once and reused on submit', () async {
    const chowk = {'name': 'Sukedhara Chowk', 'lat': 27.73, 'lon': 85.35};
    final service = fakeSearch(
      {'results': [place]},
      extra: {'results': [place, chowk]},
    );

    final results = await service.search('Sukedhara');

    expect(results.map((item) => item.name), ['Sukedhara', 'Sukedhara Chowk']);
    expect(requests.length, 2);
    expect(requests.last.path, '/v1/geocode/search');
    await service.searchSubmitted('SUKEDHARA');
    expect(requests.length, 2);
  });

  test('pressing Enter searches without tapping a suggestion', () async {
    const thamel = {'name': 'Thamel', 'lat': 27.71, 'lon': 85.31};
    final service = fakeSearch({'results': [thamel]});

    final results = await service.searchSubmitted(' THAMEL ');

    expect(requests.single.path, '/v1/geocode/search');
    expect(requests.single.queryParameters['text'], 'thamel');
    expect(results.single.name, 'Thamel');
    expect(results.single.point.longitude, 85.31);
  });
}