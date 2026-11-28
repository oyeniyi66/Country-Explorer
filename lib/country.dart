/// A country as returned by the REST Countries v5 API.
class Country {
  final String name;
  final String officialName;
  final String code;
  final String alpha3;
  final String? capital;
  final String flagUrl;
  final String region;
  final String? subregion;
  final List<String> continents;
  final int population;
  final double? areaKm2;
  final List<String> timezones;
  final List<String> languages;
  final List<String> currencies;
  final String? governmentType;
  final String? headOfState;
  final String? shortDescription;
  final String? longDescription;
  final List<String> borders;
  final List<String> callingCodes;
  final List<String> tlds;
  final String? drivingSide;
  final String? demonym;
  final bool? landlocked;
  final bool unMember;
  final bool sovereign;

  const Country({
    required this.name,
    this.officialName = '',
    this.code = '',
    this.alpha3 = '',
    this.capital,
    this.flagUrl = '',
    this.region = 'Unknown',
    this.subregion,
    this.continents = const [],
    this.population = 0,
    this.areaKm2,
    this.timezones = const [],
    this.languages = const [],
    this.currencies = const [],
    this.governmentType,
    this.headOfState,
    this.shortDescription,
    this.longDescription,
    this.borders = const [],
    this.callingCodes = const [],
    this.tlds = const [],
    this.drivingSide,
    this.demonym,
    this.landlocked,
    this.unMember = false,
    this.sovereign = false,
  });

  /// The first continent, used for grouping and display.
  String get continent => continents.isNotEmpty ? continents.first : region;

  /// A stable id: alpha-3 code when present, otherwise the name.
  String get id => alpha3.isNotEmpty ? alpha3 : name;

  /// People per km², or null when the area is unknown.
  double? get density =>
      areaKm2 == null || areaKm2 == 0 ? null : population / areaKm2!;

  factory Country.fromJson(Map<String, dynamic> json) {
    final names = _map(json['names']);
    final codes = _map(json['codes']);
    final flag = _map(json['flag']);
    final descriptions = _map(json['descriptions']);
    final classification = _map(json['classification']);
    final code = (codes['alpha_2'] as String? ?? '').toUpperCase();

    final capitals = _list(json['capitals']);
    final leaders = _list(json['leaders']).whereType<Map<String, dynamic>>();
    final headOfState = leaders
        .where((l) => _map(l['attributes'])['head_of_state'] == true)
        .firstOrNull;

    return Country(
      name: names['common'] as String? ?? 'Unknown',
      officialName: names['official'] as String? ?? '',
      code: code,
      alpha3: (codes['alpha_3'] as String? ?? '').toUpperCase(),
      capital: capitals.isNotEmpty && capitals.first is Map
          ? (capitals.first as Map)['name'] as String?
          : null,
      flagUrl: _flagUrl(flag['url_png'] as String?, code),
      region: _nonEmpty(json['region']) ?? 'Unknown',
      subregion: _nonEmpty(json['subregion']),
      continents: _strings(json['continents']),
      population: (json['population'] as num?)?.toInt() ?? 0,
      areaKm2: (_map(json['area'])['kilometers'] as num?)?.toDouble(),
      timezones: _strings(json['timezones']),
      languages: _names(json['languages']),
      currencies: _list(json['currencies'])
          .whereType<Map>()
          .map((c) {
            final name = c['name'] as String?;
            final symbol = c['symbol'] as String?;
            if (name == null) return null;
            return symbol == null || symbol.isEmpty ? name : '$name ($symbol)';
          })
          .whereType<String>()
          .toList(),
      governmentType: _nonEmpty(json['government_type']),
      headOfState: headOfState == null
          ? null
          : '${headOfState['name']}'
              '${headOfState['title'] != null ? ' (${headOfState['title']})' : ''}',
      shortDescription: _nonEmpty(descriptions['short']),
      longDescription: _nonEmpty(descriptions['long']),
      borders: _strings(json['borders']),
      callingCodes: _strings(json['calling_codes']),
      tlds: _strings(json['tlds']),
      drivingSide: _nonEmpty(_map(json['cars'])['driving_side']),
      demonym: _nonEmpty(_map(_map(json['demonyms'])['eng'])['m']),
      landlocked: json['landlocked'] as bool?,
      unMember: classification['un_member'] == true,
      sovereign: classification['sovereign'] == true,
    );
  }

  /// The API sends an empty string for some territories (e.g. Abkhazia).
  static String _flagUrl(String? url, String code) {
    if (url != null && url.isNotEmpty) return url;
    if (code.isEmpty) return '';
    return 'https://flags.restcountries.com/v5/w320/${code.toLowerCase()}.png';
  }

  static Map<String, dynamic> _map(dynamic value) =>
      value is Map<String, dynamic> ? value : const {};

  static List<dynamic> _list(dynamic value) =>
      value is List ? value : const [];

  static List<String> _strings(dynamic value) =>
      _list(value).whereType<String>().where((s) => s.isNotEmpty).toList();

  static List<String> _names(dynamic value) => _list(value)
      .whereType<Map>()
      .map((l) => l['name'] as String?)
      .whereType<String>()
      .toList();

  static String? _nonEmpty(dynamic value) =>
      value is String && value.trim().isNotEmpty ? value : null;
}
