import 'package:flutter/material.dart';

import 'country.dart';

/// The selected filters. An empty set means "no filter" for that category.
class CountryFilter {
  final Set<String> continents;
  final Set<String> timeZones;
  final Set<String> languages;

  const CountryFilter({
    this.continents = const {},
    this.timeZones = const {},
    this.languages = const {},
  });

  bool get isEmpty =>
      continents.isEmpty && timeZones.isEmpty && languages.isEmpty;

  int get count => continents.length + timeZones.length + languages.length;

  bool matches(Country country) {
    return (continents.isEmpty || country.continents.any(continents.contains)) &&
        (timeZones.isEmpty || country.timezones.any(timeZones.contains)) &&
        (languages.isEmpty || country.languages.any(languages.contains));
  }

  CountryFilter copyWith({
    Set<String>? continents,
    Set<String>? timeZones,
    Set<String>? languages,
  }) =>
      CountryFilter(
        continents: continents ?? this.continents,
        timeZones: timeZones ?? this.timeZones,
        languages: languages ?? this.languages,
      );
}

/// Shows the filter sheet and returns the chosen filter (null if dismissed).
Future<CountryFilter?> showFilterSheet(
  BuildContext context, {
  required List<Country> countries,
  required CountryFilter initial,
}) {
  return showModalBottomSheet<CountryFilter>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, controller) => FilterScreen(
        countries: countries,
        initialFilter: initial,
        scrollController: controller,
      ),
    ),
  );
}

/// Filter options (continent, language, time zone). Pops with a [CountryFilter].
class FilterScreen extends StatefulWidget {
  final List<Country> countries;
  final CountryFilter initialFilter;
  final ScrollController? scrollController;

  const FilterScreen({
    super.key,
    required this.countries,
    this.initialFilter = const CountryFilter(),
    this.scrollController,
  });

  @override
  State<FilterScreen> createState() => _FilterScreenState();
}

class _FilterScreenState extends State<FilterScreen> {
  late final List<String> _continents;
  late final List<String> _timeZones;
  late final List<String> _languages;

  late final Set<String> _selectedContinents;
  late final Set<String> _selectedTimeZones;
  late final Set<String> _selectedLanguages;

  String _languageQuery = '';
  bool _showAllLanguages = false;

  @override
  void initState() {
    super.initState();
    final countries = widget.countries;
    _continents = (countries.expand((c) => c.continents).toSet().toList())
      ..sort();
    _timeZones = (countries.expand((c) => c.timezones).toSet().toList())
      ..sort(_compareUtcOffsets);

    // Most widely spoken first: that's what people usually look for.
    final languageCounts = <String, int>{};
    for (final language in countries.expand((c) => c.languages)) {
      languageCounts[language] = (languageCounts[language] ?? 0) + 1;
    }
    _languages = languageCounts.keys.toList()
      ..sort((a, b) {
        final byCount = languageCounts[b]!.compareTo(languageCounts[a]!);
        return byCount != 0 ? byCount : a.compareTo(b);
      });

    _selectedContinents = {...widget.initialFilter.continents};
    _selectedTimeZones = {...widget.initialFilter.timeZones};
    _selectedLanguages = {...widget.initialFilter.languages};
  }

  /// Sorts "UTC-05:00" before "UTC+01:00".
  static int _compareUtcOffsets(String a, String b) {
    int minutes(String tz) {
      final m = RegExp(r'UTC([+\-−])(\d{2}):(\d{2})').firstMatch(tz);
      if (m == null) return 0;
      final value = int.parse(m[2]!) * 60 + int.parse(m[3]!);
      return m[1] == '+' ? value : -value;
    }

    return minutes(a).compareTo(minutes(b));
  }

  CountryFilter get _current => CountryFilter(
        continents: {..._selectedContinents},
        timeZones: {..._selectedTimeZones},
        languages: {..._selectedLanguages},
      );

  void _reset() {
    setState(() {
      _selectedContinents.clear();
      _selectedTimeZones.clear();
      _selectedLanguages.clear();
    });
  }

  Widget _chips(List<String> options, Set<String> selected) {
    final scheme = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: options.map((option) {
        final isSelected = selected.contains(option);
        return FilterChip(
          label: Text(option),
          selected: isSelected,
          labelStyle: TextStyle(
            color: isSelected ? scheme.onPrimary : scheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
          onSelected: (value) => setState(() {
            value ? selected.add(option) : selected.remove(option);
          }),
        );
      }).toList(),
    );
  }

  Widget _header(String title, Set<String> selected) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
      child: Row(
        children: [
          Text(title, style: theme.textTheme.titleMedium),
          if (selected.isNotEmpty) ...[
            const SizedBox(width: 8),
            CircleAvatar(
              radius: 11,
              backgroundColor: theme.colorScheme.primary,
              child: Text('${selected.length}',
                  style: TextStyle(
                      fontSize: 12, color: theme.colorScheme.onPrimary)),
            ),
            const Spacer(),
            TextButton(
              onPressed: () => setState(selected.clear),
              child: const Text('Clear'),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final resultCount = widget.countries.where(_current.matches).length;

    final query = _languageQuery.trim().toLowerCase();
    var languages = query.isEmpty
        ? _languages
        : _languages.where((l) => l.toLowerCase().contains(query)).toList();
    final hiddenLanguages =
        query.isEmpty && !_showAllLanguages ? languages.length - 16 : 0;
    if (hiddenLanguages > 0) {
      // Keep selected ones visible even when collapsed.
      languages = {...languages.take(16), ..._selectedLanguages}.toList();
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 12, 0),
          child: Row(
            children: [
              Text('Filters', style: theme.textTheme.headlineSmall),
              const Spacer(),
              TextButton(onPressed: _reset, child: const Text('Reset all')),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            controller: widget.scrollController,
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            children: [
              _header('Continent', _selectedContinents),
              _chips(_continents, _selectedContinents),
              _header('Language', _selectedLanguages),
              TextField(
                onChanged: (v) => setState(() => _languageQuery = v),
                decoration: const InputDecoration(
                  hintText: 'Search languages',
                  prefixIcon: Icon(Icons.search_rounded),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 12),
              _chips(languages, _selectedLanguages),
              if (hiddenLanguages > 0)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => setState(() => _showAllLanguages = true),
                    icon: const Icon(Icons.expand_more_rounded),
                    label: Text('Show all ${_languages.length} languages'),
                  ),
                ),
              _header('Time zone', _selectedTimeZones),
              _chips(_timeZones, _selectedTimeZones),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
            decoration: BoxDecoration(
              border: Border(
                  top: BorderSide(color: theme.colorScheme.outlineVariant)),
            ),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.pop(context, _current),
                child: Text(resultCount == 1
                    ? 'Show 1 country'
                    : 'Show $resultCount countries'),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
