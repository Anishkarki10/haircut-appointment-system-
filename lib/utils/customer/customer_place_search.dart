// Searches shop names and places, and ranks the matching results.
import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../../model/shared/shop_model.dart';

// Search ignores case and repeated spaces. Each word may match anywhere.
String normaliseSearch(String value) =>
    value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

// Checks whether a shop matches the search text.
bool matchesCustomerSearch(ShopModel shop, String query) {
  final text = normaliseSearch('${shop.name} ${shop.address}');
  return normaliseSearch(query).split(' ').every(text.contains);
}

// Put matching names ahead of address-only matches.
List<ShopModel> findCustomerShops(List<ShopModel> shops, String query) {
  final words = normaliseSearch(query).split(' ');
  final results = shops.where((shop) => matchesCustomerSearch(shop, query)).toList();
  // Orders matching places by how well they match the search.
  int rank(ShopModel shop) {
    final name = normaliseSearch(shop.name);
    final term = normaliseSearch(query);
    if (name == term) return 0;
    if (name.startsWith(term)) return 1;
    if (words.every(name.contains)) return 2;
    return 3;
  }
  if (normaliseSearch(query).isNotEmpty) {
    results.sort((a, b) {
      final order = rank(a).compareTo(rank(b));
      return order == 0 ? a.name.toLowerCase().compareTo(b.name.toLowerCase()) : order;
    });
  }
  return results;
}

// A geographic suggestion is not a registered or bookable barber shop.
class CustomerPlace {
  const CustomerPlace({required this.name, required this.address, required this.point});

  final String name;
  final String address;
  final LatLng point;
}

// Use Geoapify when a key is configured, otherwise use the Photon demo.
class CustomerPlaceSearch {
  CustomerPlaceSearch({http.Client? client, String? apiKey})
      : _client = client ?? http.Client(),
        _apiKey = (apiKey ?? const String.fromEnvironment('GEOAPIFY_API_KEY')).trim();

  final http.Client _client;
  final String _apiKey;
  final Map<String, List<CustomerPlace>> _cache = {};
  final Map<String, Future<List<CustomerPlace>>> _pending = {};

  bool get usesGeoapify => _apiKey.isNotEmpty;
  String get providerName => usesGeoapify ? 'Geoapify' : 'Photon';

  // Autocomplete asks for more candidates, supplementing sparse results.
  Future<List<CustomerPlace>> search(String text) async {
    final query = normaliseSearch(text);
    if (query.length < 3) return [];
    final key = 'suggest:$query';
    if (_cache.containsKey(key)) return _cache[key]!;
    final suggestions = await _request(query);
    var results = suggestions;
    if (usesGeoapify && suggestions.length < 5) {
      try {
        // Supplement the list with real geocoding matches, not invented places.
        final extra = await searchSubmitted(query);
        final seen = <String>{};
        results = [...suggestions, ...extra].where((place) {
          final key = '${normaliseSearch(place.name)}|${place.point.latitude.toStringAsFixed(5)}|${place.point.longitude.toStringAsFixed(5)}';
          return seen.add(key);
        }).take(20).toList();
      } catch (_) {
        if (suggestions.isEmpty) rethrow;
        // Return useful results, but retry the failed lookup on the next search.
        return suggestions;
      }
    }
    _remember(key, results);
    return results;
  }

  // A submitted search resolves the whole typed place, not just a prefix.
  Future<List<CustomerPlace>> searchSubmitted(String text) async {
    final query = normaliseSearch(text);
    if (query.isEmpty) return [];
    final key = usesGeoapify ? 'submitted:$query' : 'suggest:$query';
    if (_cache.containsKey(key)) return _cache[key]!;
    final results = await _request(query, submitted: true);
    _remember(key, results);
    return results;
  }

  // Keeps a lookup result so it can be reused.
  void _remember(String key, List<CustomerPlace> result) {
    if (result.isEmpty) return;
    if (_cache.length >= 60) _cache.remove(_cache.keys.first);
    _cache[key] = List<CustomerPlace>.unmodifiable(result);
  }

  // Requests place results from the search service.
  Future<List<CustomerPlace>> _request(String query, {bool submitted = false}) {
    // Photon uses one endpoint. Geoapify separates autocomplete and submission.
    final key = usesGeoapify && submitted ? 'full:$query' : 'suggest:$query';
    return _pending.putIfAbsent(key, () {
      return _fetch(query, submitted: submitted).whenComplete(() {
        _pending.remove(key);
      });
    });
  }

  // Loads the place search response.
  Future<List<CustomerPlace>> _fetch(String query, {required bool submitted}) async {
    // Prefer Nepal locations and Kathmandu without sending personal GPS data.
    final url = usesGeoapify
        ? Uri.https('api.geoapify.com', submitted ? '/v1/geocode/search' : '/v1/geocode/autocomplete', {
      'text': query,
      'format': 'json',
      'limit': '20',
      'lang': 'en',
      'filter': 'countrycode:np',
      'bias': 'proximity:85.3240,27.7172',
      'apiKey': _apiKey,
    })
        : Uri.https('photon.komoot.io', '/api/', {
      'q': query,
      'limit': '6',
      'lat': '27.7172',
      'lon': '85.3240',
      'lang': 'en',
    });

    // Never expose request URLs or exception text: they may contain the key.
    final http.Response response;
    try {
      response = await _client.get(url, headers: {
        'Accept': 'application/json',
        'User-Agent': 'KapalTime/1.0 (student project)',
      }).timeout(const Duration(seconds: 12));
    } on TimeoutException {
      throw StateError('$providerName timed out. Try again.');
    } catch (_) {
      throw StateError('Could not connect to $providerName. Check internet or DNS.');
    }
    if (response.statusCode != 200) {
      final status = response.statusCode;
      if (status == 401 || status == 403) {
        throw StateError('$providerName denied access (HTTP $status). Check the API key or provider access.');
      }
      if (status == 429) {
        throw StateError('$providerName request limit reached (HTTP 429). Try later.');
      }
      throw StateError('$providerName returned HTTP $status. Try again.');
    }

    final List<CustomerPlace> result;
    try {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      final listKey = usesGeoapify ? 'results' : 'features';
      if (data is! Map || data[listKey] is! List) {
        throw const FormatException('Unexpected response');
      }
      result = usesGeoapify ? parseGeoapifyPlaces(data) : parsePlaces(data);
    } on FormatException {
      throw StateError('$providerName returned an invalid response. Try again.');
    }

    return result;
  }

  // Converts Geoapify search data to customer place results.
  static List<CustomerPlace> parseGeoapifyPlaces(dynamic data) {
    if (data is! Map || data['results'] is! List) return [];
    final places = <CustomerPlace>[];
    final seen = <String>{};
    for (final item in data['results'] as List) {
      if (item is! Map || item['lat'] is! num || item['lon'] is! num) continue;
      final lat = (item['lat'] as num).toDouble();
      final lon = (item['lon'] as num).toDouble();
      if ((lat == 0 && lon == 0) || !lat.isFinite || !lon.isFinite || lat.abs() > 85.05112878 || lon.abs() > 180) continue;
      String field(String key) => item[key] is String ? (item[key] as String).trim() : '';
      final name = [field('name'), field('address_line1'), field('suburb'), field('city'), field('formatted')]
          .firstWhere((value) => value.isNotEmpty, orElse: () => '');
      if (name.isEmpty) continue;
      final address = [field('address_line2'), field('formatted')]
          .firstWhere((value) => value.isNotEmpty && value != name, orElse: () => '');
      final key = '${normaliseSearch(name)}|${lat.toStringAsFixed(5)}|${lon.toStringAsFixed(5)}';
      if (!seen.add(key)) continue;
      places.add(CustomerPlace(name: name, address: address, point: LatLng(lat, lon)));
    }
    return places;
  }

  // Converts the returned place data to the local model.
  static List<CustomerPlace> parsePlaces(dynamic data) {
    if (data is! Map || data['features'] is! List) return [];
    final places = <CustomerPlace>[];
    final seen = <String>{};
    for (final feature in data['features'] as List) {
      if (feature is! Map) continue;
      final geometry = feature['geometry'];
      final properties = feature['properties'];
      if (geometry is! Map || properties is! Map) continue;
      if (geometry['type'] != null && geometry['type'] != 'Point') continue;
      final coordinates = geometry['coordinates'];
      if (coordinates is! List || coordinates.length < 2 ||
          coordinates[0] is! num || coordinates[1] is! num) {
        continue;
      }
      // GeoJSON coordinates are longitude first, latitude second.
      final lon = (coordinates[0] as num).toDouble();
      final lat = (coordinates[1] as num).toDouble();
      if ((lat == 0 && lon == 0) || !lat.isFinite || !lon.isFinite || lat.abs() > 85.05112878 ||
          lon.abs() > 180) {
        continue;
      }
      String field(String key) => properties[key] is String
          ? (properties[key] as String).trim() : '';
      final streetAddress = [field('housenumber'), field('street')]
          .where((part) => part.isNotEmpty).join(' ');
      final name = [field('name'), streetAddress, field('locality'), field('city'), field('state')]
          .firstWhere((part) => part.isNotEmpty, orElse: () => '');
      if (name.isEmpty) continue;
      final parts = <String>[];
      for (final part in [streetAddress, field('locality'), field('district'),
        field('city'), field('county'), field('state'), field('country')]) {
        if (part.isNotEmpty && normaliseSearch(part) != normaliseSearch(name) &&
            !parts.any((other) => normaliseSearch(other) == normaliseSearch(part))) {
          parts.add(part);
        }
      }
      final key = '${normaliseSearch(name)}|${lat.toStringAsFixed(5)}|${lon.toStringAsFixed(5)}';
      if (!seen.add(key)) continue;
      places.add(CustomerPlace(name: name, address: parts.join(', '), point: LatLng(lat, lon)));
    }
    return places;
  }

  // Only called after the customer requests the area name.
  Future<String?> areaName(LatLng point) async {
    if (!usesGeoapify) return null;
    final url = Uri.https('api.geoapify.com', '/v1/geocode/reverse', {
      'lat': point.latitude.toStringAsFixed(3),
      'lon': point.longitude.toStringAsFixed(3),
      'apiKey': _apiKey, 'format': 'json', 'lang': 'en',
    });
    final response = await _client.get(url).timeout(const Duration(seconds: 6));
    if (response.statusCode != 200) return null;
    final results = jsonDecode(utf8.decode(response.bodyBytes))['results'];
    if (results is! List || results.isEmpty || results.first is! Map) return null;
    final place = results.first as Map;
    String first(List<String> keys) {
      for (final key in keys) {
        final value = place[key];
        if (value is String && value.trim().isNotEmpty) return value.trim();
      }
      return '';
    }
    final labels = {
      first(['neighbourhood', 'suburb', 'district']),
      first(['city', 'town', 'village', 'county']),
    }..remove('');
    return labels.isEmpty ? null : labels.join(', ');
  }

  void dispose() => _client.close();
}