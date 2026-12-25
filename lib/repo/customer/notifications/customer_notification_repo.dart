import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

// Notification history and settings belong to one customer on this device.
class CustomerNotificationRepo {
  String key(String uid) => 'customer_notifications_v2_$uid';

  Future<Map<String, dynamic>> load(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(key(uid));
    return saved == null ? {} : Map<String, dynamic>.from(jsonDecode(saved) as Map);
  }

  Future<void> save(String uid, Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setString(key(uid), jsonEncode(data))) {
      throw StateError('Notification settings could not be saved.');
    }
  }
}