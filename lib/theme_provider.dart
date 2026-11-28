import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Light / dark / follow-system theme choice, saved between launches.
class ThemeProvider extends ChangeNotifier {
  static const _key = 'themeMode';

  ThemeMode _mode = ThemeMode.system;
  ThemeMode get mode => _mode;

  ThemeProvider() {
    _load();
  }

  /// Whether the app is currently showing dark colours.
  bool isDark(BuildContext context) =>
      _mode == ThemeMode.dark ||
      (_mode == ThemeMode.system &&
          MediaQuery.platformBrightnessOf(context) == Brightness.dark);

  Future<void> setMode(ThemeMode mode) async {
    _mode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, mode.name);
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_key);
    // Older versions stored a bool.
    final legacy = prefs.getBool('isDarkMode');
    _mode = ThemeMode.values.where((m) => m.name == saved).firstOrNull ??
        (legacy == null
            ? ThemeMode.system
            : (legacy ? ThemeMode.dark : ThemeMode.light));
    notifyListeners();
  }
}
