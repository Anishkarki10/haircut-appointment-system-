// Used by Customer · Discover.
// Reads shop creation dates for New to KapalTime so edits do not reset the date.
// Read the original listing dates without changing the barber's shop documents.
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:http/http.dart' as http;

import '../model/shop_model.dart';

class CustomerListingRepo {
  // Firestore stores createTime outside the fields returned by doc.data().
  // Discover requests these dates together instead of asking for a date on each card.
  Future<Map<String, DateTime>> loadDates(String uid) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.uid != uid) throw StateError('Account changed');
    final token = await user.getIdToken();
    if (token == null) throw StateError('Sign in again');

    // Request only a small field. The response also includes each document's name and date.
    final project = Firebase.app().options.projectId;
    final url = Uri.https('firestore.googleapis.com',
        '/v1/projects/$project/databases/(default)/documents:runQuery');
    final response = await http.post(url, headers: {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    }, body: jsonEncode({
      'structuredQuery': {
        'from': [{'collectionId': 'shops'}],
        'select': {'fields': [{'fieldPath': 'barberId'}]},
        'where': {
          'fieldFilter': {
            'field': {'fieldPath': 'acceptingClients'},
            'op': 'EQUAL',
            'value': {'booleanValue': true},
          },
        },
      },
    })).timeout(const Duration(seconds: 12));

    if (response.statusCode != 200) throw StateError('Listing dates unavailable');
    return readDates(jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>);
  }

  static Map<String, DateTime> readDates(List<dynamic> rows) {
    final dates = <String, DateTime>{};
    for (final row in rows) {
      if (row is! Map) continue;
      if (row.containsKey('error')) throw StateError('Incomplete listing dates');
      final doc = row['document'];
      if (doc is! Map) continue;
      final name = doc['name'];
      final time = doc['createTime'];
      if (name is! String || time is! String) continue;
      final date = DateTime.tryParse(time);
      if (date != null) dates[name.split('/').last] = date.toUtc();
    }
    return dates;
  }

  // One calendar month back, keeping the time and clamping March 31 to February's end.
  static List<ShopModel> newest(List<ShopModel> shops,
      Map<String, DateTime> dates, DateTime now) {
    final end = now.toUtc();
    final lastDay = DateTime.utc(end.year, end.month, 0).day;
    final start = DateTime.utc(end.year, end.month - 1,
        end.day > lastDay ? lastDay : end.day, end.hour, end.minute,
        end.second, end.millisecond, end.microsecond);
    final result = shops.where((shop) {
      final date = dates[shop.placeId];
      return date != null && !date.isBefore(start) && !date.isAfter(end);
    }).toList();
    result.sort((a, b) => dates[b.placeId]!.compareTo(dates[a.placeId]!));
    return result;
  }
}