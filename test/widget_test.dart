import 'dart:convert';

import 'package:country_explorer/api_service.dart';
import 'package:country_explorer/country.dart';
import 'package:country_explorer/filter_screen.dart';
import 'package:country_explorer/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _country(
  String name,
  String code, {
  String? capital,
  List<String> continents = const ['Africa'],
  List<String> timezones = const ['UTC+01:00'],
  List<String> languages = const ['English'],
}) =>
    {
      'names': {'common': name, 'official': 'Republic of $name'},
      'codes': {'alpha_2': code, 'alpha_3': '${code}X'},
      'capitals': [
        if (capital != null) {'name': capital}
      ],
      'flag': {'url_png': 'https://example.com/$code.png'},
      'region': continents.first,
      'continents': continents,
      'population': 1000000,
      'timezones': timezones,
      'languages': [
        for (final l in languages) {'name': l}
      ],
    };

/// A fake API that serves [all] in pages of [pageSize].
MockClient _fakeApi(List<Map<String, dynamic>> all, {int pageSize = 100}) {
  return MockClient((request) async {
    if (request.headers['Authorization'] != 'Bearer test-key') {
      return http.Response('{"errors":[]}', 401);
    }
    final offset = int.parse(request.url.queryParameters['offset'] ?? '0');
    final page = all.skip(offset).take(pageSize).toList();
    return http.Response(
      jsonEncode({
        'data': {
          'objects': page,
          'meta': {
            'count': page.length,
            'more': offset + page.length < all.length,
          },
        },
      }),
      200,
    );
  });
}

final _sample = [
  _country('Nigeria', 'NG',
      capital: 'Abuja', languages: ['English', 'Yoruba']),
  _country('Ghana', 'GH', capital: 'Accra'),
  _country('France', 'FR',
      capital: 'Paris',
      continents: ['Europe'],
      timezones: ['UTC+01:00'],
      languages: ['French']),
  _country('Antarctica', 'AQ',
      continents: ['Antarctica'], timezones: ['UTC-03:00'], languages: []),
];

/// Same data without flags, so widget tests don't load network images.
final _noFlags = [
  for (final c in _sample)
    {
      ...c,
      'codes': {'alpha_2': '', 'alpha_3': (c['codes'] as Map)['alpha_3']},
      'flag': {'url_png': ''},
    }
];

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Country.fromJson', () {
    test('parses v5 fields and handles missing ones', () {
      final c = Country.fromJson(_sample.first);
      expect(c.name, 'Nigeria');
      expect(c.code, 'NG');
      expect(c.capital, 'Abuja');
      expect(c.continent, 'Africa');
      expect(c.languages, ['English', 'Yoruba']);

      final empty = Country.fromJson({});
      expect(empty.name, 'Unknown');
      expect(empty.capital, isNull);
      expect(empty.population, 0);
    });
  });

  group('ApiService', () {
    test('follows pagination and sorts by name', () async {
      final api = ApiService(
          client: _fakeApi(_sample, pageSize: 3), apiKey: 'test-key');
      // ApiService asks for 100 per page; the fake returns 3 and says more.
      final countries = await api.fetchCountries();
      expect(countries.map((c) => c.name),
          ['Antarctica', 'France', 'Ghana', 'Nigeria']);
    });

    test('reports a missing key without calling the network', () async {
      final api = ApiService(
          client: MockClient((_) async => fail('should not request')),
          apiKey: '');
      expect(api.fetchCountries(), throwsA(isA<ApiException>()));
    });

    test('reports an invalid key', () async {
      final api = ApiService(client: _fakeApi(_sample), apiKey: 'wrong');
      expect(
        api.fetchCountries(),
        throwsA(isA<ApiException>().having(
            (e) => e.message, 'message', contains('invalid'))),
      );
    });
  });

  group('CountryFilter', () {
    final countries = _sample.map(Country.fromJson).toList();

    test('combines categories with AND and options with OR', () {
      const filter = CountryFilter(
          continents: {'Africa', 'Europe'}, languages: {'English'});
      expect(countries.where(filter.matches).map((c) => c.name),
          ['Nigeria', 'Ghana']);
    });
  });

  testWidgets('explore tab lists, searches and opens details',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    final api = ApiService(client: _fakeApi(_noFlags), apiKey: 'test-key');
    await tester.pumpWidget(MyApp(api: api));
    await tester.pumpAndSettle();

    expect(find.text('Nigeria'), findsOneWidget);
    expect(find.text('France'), findsOneWidget);
    expect(find.text('4 countries and territories'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'accra');
    await tester.pumpAndSettle();
    expect(find.text('Ghana'), findsOneWidget);
    expect(find.text('Nigeria'), findsNothing);

    await tester.tap(find.text('Ghana'));
    await tester.pumpAndSettle();
    expect(find.text('Republic of Ghana'), findsOneWidget);
    expect(find.text('Accra'), findsOneWidget);
  });

  testWidgets('continent chip filters the list', (tester) async {
    final api = ApiService(client: _fakeApi(_noFlags), apiKey: 'test-key');
    await tester.pumpWidget(MyApp(api: api));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ChoiceChip, 'Europe'));
    await tester.pumpAndSettle();
    expect(find.text('France'), findsOneWidget);
    expect(find.text('Nigeria'), findsNothing);
    expect(find.text('1 country'), findsOneWidget);
  });

  testWidgets('favourites can be added and shown', (tester) async {
    final api = ApiService(client: _fakeApi(_noFlags), apiKey: 'test-key');
    await tester.pumpWidget(MyApp(api: api));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Add to favourites').first); // Antarctica
    await tester.pumpAndSettle();
    await tester.tap(find.text('Favourites'));
    await tester.pumpAndSettle();
    expect(find.text('1 saved'), findsOneWidget);
    expect(find.text('Antarctica'), findsWidgets);
  });

  testWidgets('shows an error with retry when the key is missing',
      (tester) async {
    final api = ApiService(client: _fakeApi(_noFlags), apiKey: '');
    await tester.pumpWidget(MyApp(api: api));
    await tester.pumpAndSettle();

    expect(find.textContaining('No API key set'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });
}
