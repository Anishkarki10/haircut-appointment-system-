// Used by Customer · Notifications and Notification Settings.
// Loads alerts and manages the customer's notification choices.
// Saves the notification inbox and preferences separately for each customer.
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

// Notification history and settings belong to one customer on this device.
class CustomerNotificationRepo {
  // Store each customer's notification history under their own local preference key.
  String key(String uid) => 'customer_notifications_v2_$uid';

  // Read the stored notification JSON and return it as a map.
  Future<Map<String, dynamic>> load(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(key(uid));
    return saved == null ? {} : Map<String, dynamic>.from(jsonDecode(saved) as Map);
  }

  // Encode the inbox and settings as JSON before writing them to device preferences.
  Future<void> save(String uid, Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setString(key(uid), jsonEncode(data))) {
      throw StateError('Notification settings could not be saved.');
    }
  }
}