import 'dart:convert';

import 'package:http/http.dart' as http;

import 'country.dart';

/// Thrown when the countries request fails, with a message safe to show users.
class ApiException implements Exception {
  final String message;
  const ApiException(this.message);

  @override
  String toString() => message;
}

/// Client for the REST Countries v5 API (https://restcountries.com).
///
/// The API key is supplied at build time so it never lives in source control:
///   flutter run --dart-define=RC_API_KEY=your_key
class ApiService {
  /// Can be overridden with --dart-define=RC_BASE_URL=... (e.g. a proxy).
  static const String baseUrl = String.fromEnvironment(
    'RC_BASE_URL',
    defaultValue: 'https://api.restcountries.com/countries/v5',
  );
  static const String defaultApiKey = String.fromEnvironment('RC_API_KEY');

  /// Max page size on the free plan.
  static const int pageSize = 100;

  /// Only the fields the app uses, to keep responses small.
  /// ('leaders' is paid-plan only, so it is not requested.)
  static const List<String> fields = [
    'names.common',
    'names.official',
    'codes.alpha_2',
    'codes.alpha_3',
    'capitals',
    'flag.url_png',
    'region',
    'subregion',
    'continents',
    'population',
    'area',
    'timezones',
    'languages',
    'currencies',
    'government_type',
    'descriptions',
    'borders',
    'calling_codes',
    'tlds',
    'cars',
    'demonyms',
    'landlocked',
    'classification',
  ];

  final http.Client _client;
  final String apiKey;

  ApiService({http.Client? client, this.apiKey = defaultApiKey})
      : _client = client ?? http.Client();

  /// Fetches every country, following the API's pagination.
  Future<List<Country>> fetchCountries() async {
    final raw = await fetchCountriesJson();
    return raw.map(Country.fromJson).toList()
      ..sort((a, b) => a.name.compareTo(b.name));
  }

  /// Fetches every country as raw JSON objects (used for offline caching).
  Future<List<Map<String, dynamic>>> fetchCountriesJson() async {
    if (apiKey.isEmpty) {
      throw const ApiException(
        'No API key set. Run the app with '
        '--dart-define=RC_API_KEY=your_key (get a free key at restcountries.com).',
      );
    }

    final objects = <Map<String, dynamic>>[];
    var offset = 0;
    var useFieldFilter = true;

    while (true) {
      final Map<String, dynamic> page;
      try {
        page = await _getPage(offset, useFieldFilter);
      } on _BadRequest {
        if (!useFieldFilter) rethrow;
        // Fall back to the full objects if the field list is rejected.
        useFieldFilter = false;
        continue;
      }

      final pageObjects = (page['objects'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .toList();
      objects.addAll(pageObjects);

      final meta = page['meta'] as Map<String, dynamic>? ?? const {};
      final count = (meta['count'] as num?)?.toInt() ?? pageObjects.length;
      final more = meta['more'] as bool? ?? count >= pageSize;
      if (!more || count == 0) break;
      offset += count;
    }
    return objects;
  }

  Future<Map<String, dynamic>> _getPage(int offset, bool useFieldFilter) async {
    final uri = Uri.parse(baseUrl).replace(queryParameters: {
      'limit': '$pageSize',
      'offset': '$offset',
      if (useFieldFilter) 'response_fields': fields.join(','),
    });

    final http.Response response;
    try {
      response = await _client.get(uri, headers: {
        'Authorization': 'Bearer $apiKey',
        'Accept': 'application/json',
      });
    } catch (_) {
      throw const ApiException(
          'Could not reach the server. Check your internet connection.');
    }

    switch (response.statusCode) {
      case 200:
        final body = jsonDecode(utf8.decode(response.bodyBytes));
        return (body as Map<String, dynamic>)['data'] as Map<String, dynamic>;
      case 400:
        throw _BadRequest();
      case 401:
        throw const ApiException('The API key is missing or invalid.');
      case 403:
        throw ApiException(_serverMessage(response) ??
            'The API key is not allowed to make this request.');
      case 429:
        throw const ApiException('Too many requests. Please try again shortly.');
      default:
        throw ApiException(_serverMessage(response) ??
            'Failed to load countries (HTTP ${response.statusCode}).');
    }
  }

  /// The first error message from an API error body, if there is one.
  static String? _serverMessage(http.Response response) {
    try {
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      final errors = (body as Map<String, dynamic>)['errors'] as List;
      return (errors.first as Map)['message'] as String?;
    } catch (_) {
      return null;
    }
  }
}

class _BadRequest extends ApiException {
  _BadRequest() : super('The server rejected the request.');
}
