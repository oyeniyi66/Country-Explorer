import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'country.dart';

/// The user's saved countries, stored by country id.
class FavoritesProvider extends ChangeNotifier {
  static const _key = 'favorites';

  final Set<String> _ids = {};

  FavoritesProvider() {
    _load();
  }

  Set<String> get ids => Set.unmodifiable(_ids);

  bool isFavorite(Country country) => _ids.contains(country.id);

  Future<void> toggle(Country country) async {
    if (!_ids.remove(country.id)) _ids.add(country.id);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, _ids.toList());
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    _ids.addAll(prefs.getStringList(_key) ?? const []);
    notifyListeners();
  }
}
