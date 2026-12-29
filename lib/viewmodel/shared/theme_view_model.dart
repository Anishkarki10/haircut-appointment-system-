import 'package:flutter/material.dart';

import '../../utils/shared/app_preferences.dart';

// US107: Manage the selected application theme.
class ThemeViewModel extends ChangeNotifier {
  bool _darkMode;
  bool _saving = false;

  ThemeViewModel({bool darkMode = false})
      : _darkMode = darkMode;

  bool get isDarkMode => _darkMode;
  bool get saving => _saving;

  // Return the theme currently selected by the user.
  ThemeMode get themeMode =>
      _darkMode ? ThemeMode.dark : ThemeMode.light;

  // Change the theme and save the preference.
  Future<bool> setDarkMode(bool enabled) async {
    if (_saving) return false;
    if (_darkMode == enabled) return true;

    _saving = true;
    notifyListeners();

    try {
      await AppPreferences.saveDarkMode(enabled);

      _darkMode = enabled;
      return true;
    } catch (_) {
      return false;
    } finally {
      _saving = false;
      notifyListeners();
    }
  }
}