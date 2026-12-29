import 'package:shared_preferences/shared_preferences.dart';

// Keep simple local preferences in one place, using the same API as class.
class AppPreferences {
  static const userIdKey = 'userId';
  static const roleKey = 'userRole';

  static Future<SharedPreferences> getPreferences() {
    return SharedPreferences.getInstance();

  }
  // US105: Remember if the welcome walkthrough is completed.
  static const walkthroughKey = 'welcome_walkthrough_completed';

  // Check whether the user has already seen the walkthrough.
  static Future<bool> hasCompletedWalkthrough() async {
    final prefs = await getPreferences();

    return prefs.getBool(walkthroughKey) ?? false;
  }

  // Save the status when the user skips or finishes the walkthrough.
  static Future<void> completeWalkthrough() async {
    final prefs = await getPreferences();

    if (!await prefs.setBool(walkthroughKey, true)) {
      throw StateError('Unable to save walkthrough status');
    }
  }
  // US107: Remember the selected app appearance.
  static const darkModeKey = 'dark_mode_enabled';

  // Use light mode by default.
  static Future<bool> getDarkMode() async {
    final prefs = await getPreferences();
    return prefs.getBool(darkModeKey) ?? false;
  }

  // Save the theme preference for future app launches.
  static Future<void> saveDarkMode(bool enabled) async {
    final prefs = await getPreferences();

    if (!await prefs.setBool(darkModeKey, enabled)) {
      throw StateError('Unable to save theme preference');
    }
  }

  // Store only the account ID and role, never a password or token.
  static Future<void> saveLogin(String uid, String role) async {
    final prefs = await getPreferences();
    // Write the UID last so a partial save cannot restore an old account.
    if (!await prefs.remove(userIdKey)) {
      throw StateError('Unable to clear old login');
    }
    if (!await prefs.setString(roleKey, role) ||
        !await prefs.setString(userIdKey, uid)) {
      throw StateError('Unable to save login');
    }
  }

  static Future<String?> getUserId() async {
    final prefs = await getPreferences();
    return prefs.getString(userIdKey);
  }

  static Future<String?> getRole() async {
    final prefs = await getPreferences();
    return prefs.getString(roleKey);
  }

  // Remove the login only. Keep favourites and notifications preferences.
  static Future<void> clearLogin() async {
    final prefs = await getPreferences();
    final removedId = await prefs.remove(userIdKey);
    final removedRole = await prefs.remove(roleKey);
    if (!removedId || !removedRole) {
      throw StateError('Unable to clear saved login');
    }
  }

  // US36: when the salon last opened its alerts (milliseconds), per account.
  static String alertsSeenKey(String uid) => 'barber_alerts_seen_$uid';

  static Future<int?> getAlertsSeen(String uid) async {
    final prefs = await getPreferences();
    return prefs.getInt(alertsSeenKey(uid));
  }

  static Future<void> saveAlertsSeen(String uid, int millis) async {
    final prefs = await getPreferences();
    await prefs.setInt(alertsSeenKey(uid), millis);
  }

  // Preserve the existing key so customers do not lose their saved shops.
  static String favouritesKey(String uid) => 'customer_favourites_$uid';

  static Future<List<String>> getFavourites(String uid) async {
    final prefs = await getPreferences();
    return prefs.getStringList(favouritesKey(uid)) ?? [];
  }

  static Future<void> saveFavourites(String uid, List<String> ids) async {
    final prefs = await getPreferences();
    if (!await prefs.setStringList(favouritesKey(uid), ids)) {
      throw StateError('Unable to save favourites');
    }
  }

  static Future<void> clearFavourites(String uid) async {
    final prefs = await getPreferences();
    if (!await prefs.remove(favouritesKey(uid))) {
      throw StateError('Unable to remove favourites');
    }
  }
  // Device-local and isolated by Firebase customer ID.
  static Future<List<String>> getRecentShops(String uid) async {
    final prefs = await getPreferences();
    return prefs.getStringList('customer_recent_$uid') ?? [];
  }

  static Future<void> saveRecentShops(String uid, List<String> ids) async {
    final prefs = await getPreferences();
    if (!await prefs.setStringList('customer_recent_$uid', ids.take(10).toList())) {
      throw StateError('Unable to save recent shops');
    }
  }

  static Future<Set<String>> getReadNotices(String uid) async {
    final prefs = await getPreferences();
    return (prefs.getStringList('customer_read_notices_$uid') ?? []).toSet();
  }

  static Future<void> saveReadNotices(String uid, Set<String> ids) async {
    final prefs = await getPreferences();
    if (!await prefs.setStringList('customer_read_notices_$uid', ids.toList())) {
      throw StateError('Unable to save notifications status');
    }
  }
}