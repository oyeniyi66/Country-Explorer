import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_service.dart';
import 'country.dart';

/// Loads countries from the API and keeps an offline copy.
///
/// The cached copy is shown straight away and refreshed from the API when it
/// is older than [maxAge], which also saves API quota.
class CountriesProvider extends ChangeNotifier {
  static const _cacheKey = 'countriesCache.v1';
  static const _cacheTimeKey = 'countriesCacheTime.v1';
  static const maxAge = Duration(hours: 24);

  final ApiService _api;

  CountriesProvider({ApiService? api}) : _api = api ?? ApiService() {
    load();
  }

  List<Country> _countries = [];
  Map<String, Country> _byAlpha3 = {};
  bool _loading = false;
  String? _error;
  DateTime? _updatedAt;

  List<Country> get countries => _countries;
  bool get isLoading => _loading;
  String? get error => _error;
  DateTime? get updatedAt => _updatedAt;

  Country? byAlpha3(String code) => _byAlpha3[code.toUpperCase()];

  Country? byId(String id) =>
      _byAlpha3[id] ?? _countries.where((c) => c.id == id).firstOrNull;

  /// Shows cached data if there is any, then refreshes when it is stale.
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString(_cacheKey);
    final time = prefs.getInt(_cacheTimeKey);
    if (cached != null && time != null) {
      try {
        _set((jsonDecode(cached) as List).cast<Map<String, dynamic>>(),
            DateTime.fromMillisecondsSinceEpoch(time));
      } catch (_) {
        // Corrupt cache: ignore and fetch again.
      }
    }
    final stale = _updatedAt == null ||
        DateTime.now().difference(_updatedAt!) > maxAge;
    if (stale) await refresh();
  }

  /// Fetches fresh data from the API.
  Future<void> refresh() async {
    if (_loading) return;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final raw = await _api.fetchCountriesJson();
      final now = DateTime.now();
      _set(raw, now);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, jsonEncode(raw));
      await prefs.setInt(_cacheTimeKey, now.millisecondsSinceEpoch);
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  void _set(List<Map<String, dynamic>> raw, DateTime time) {
    _countries = raw.map(Country.fromJson).toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    _byAlpha3 = {
      for (final c in _countries)
        if (c.alpha3.isNotEmpty) c.alpha3: c,
    };
    _updatedAt = time;
    notifyListeners();
  }
}
