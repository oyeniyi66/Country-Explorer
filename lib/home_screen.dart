import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'countries_provider.dart';
import 'country.dart';
import 'filter_screen.dart';
import 'format.dart';
import 'theme_provider.dart';
import 'widgets.dart';

enum SortBy {
  name('Name', Icons.sort_by_alpha_rounded),
  population('Population', Icons.groups_rounded),
  area('Area', Icons.straighten_rounded);

  final String label;
  final IconData icon;
  const SortBy(this.label, this.icon);
}

/// The Explore tab: search, quick continent chips, filters, sort and views.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchController = TextEditingController();
  final _random = Random();

  String _query = '';
  CountryFilter _filter = const CountryFilter();
  SortBy _sort = SortBy.name;
  bool _grid = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Country> _visible(List<Country> all) {
    final query = _query.trim().toLowerCase();
    final result = all.where((c) {
      final matchesSearch = query.isEmpty ||
          c.name.toLowerCase().contains(query) ||
          (c.capital?.toLowerCase().contains(query) ?? false) ||
          c.code.toLowerCase() == query;
      return matchesSearch && _filter.matches(c);
    }).toList();

    switch (_sort) {
      case SortBy.name:
        break; // Already alphabetical.
      case SortBy.population:
        result.sort((a, b) => b.population.compareTo(a.population));
      case SortBy.area:
        result.sort((a, b) => (b.areaKm2 ?? 0).compareTo(a.areaKm2 ?? 0));
    }
    return result;
  }

  void _clearAll() {
    _searchController.clear();
    setState(() {
      _query = '';
      _filter = const CountryFilter();
    });
  }

  Future<void> _openFilters(List<Country> countries) async {
    final result = await showFilterSheet(context,
        countries: countries, initial: _filter);
    if (result != null) setState(() => _filter = result);
  }

  void _surpriseMe(List<Country> countries) {
    if (countries.isEmpty) return;
    openCountry(context, countries[_random.nextInt(countries.length)]);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CountriesProvider>();
    final all = provider.countries;
    final visible = _visible(all);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: provider.refresh,
          edgeOffset: 140,
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: _Header(
                  countryCount: all.length,
                  onSurprise: all.isEmpty ? null : () => _surpriseMe(all),
                ),
              ),
              PinnedHeaderSliver(child: _searchBar(context, all)),
              if (all.isNotEmpty) ...[
                SliverToBoxAdapter(child: _continentChips(all)),
                SliverToBoxAdapter(child: _resultsBar(context, visible)),
              ],
              ..._content(context, provider, all, visible),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _searchBar(BuildContext context, List<Country> all) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      color: scheme.surface,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _query = v),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search countries or capitals',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Badge(
            isLabelVisible: !_filter.isEmpty,
            label: Text('${_filter.count}'),
            backgroundColor: scheme.tertiary,
            child: IconButton.filled(
              tooltip: 'Filters',
              style: IconButton.styleFrom(
                minimumSize: const Size(52, 52),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
              onPressed: all.isEmpty ? null : () => _openFilters(all),
              icon: const Icon(Icons.tune_rounded),
            ),
          ),
        ],
      ),
    );
  }

  Widget _continentChips(List<Country> all) {
    final continents = all.expand((c) => c.continents).toSet().toList()..sort();
    final selected = _filter.continents;
    final scheme = Theme.of(context).colorScheme;

    Widget chip(String label, bool isSelected, VoidCallback onTap) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ChoiceChip(
            label: Text(label),
            selected: isSelected,
            onSelected: (_) => onTap(),
            labelStyle: TextStyle(
              color: isSelected ? scheme.onPrimary : scheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        );

    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          chip('All', selected.isEmpty, () {
            setState(() => _filter = _filter.copyWith(continents: {}));
          }),
          for (final continent in continents)
            chip(continent, selected.length == 1 && selected.contains(continent),
                () {
              setState(() => _filter = _filter.copyWith(
                  continents:
                      selected.contains(continent) && selected.length == 1
                          ? {}
                          : {continent}));
            }),
        ],
      ),
    );
  }

  Widget _resultsBar(BuildContext context, List<Country> visible) {
    final theme = Theme.of(context);
    final hasCriteria = _query.isNotEmpty || !_filter.isEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 8, 4),
      child: Row(
        children: [
          Flexible(
            child: Text(
              '${visible.length} ${visible.length == 1 ? 'country' : 'countries'}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelLarge
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
          if (hasCriteria)
            TextButton(onPressed: _clearAll, child: const Text('Clear')),
          const Spacer(),
          PopupMenuButton<SortBy>(
            tooltip: 'Sort',
            initialValue: _sort,
            onSelected: (s) => setState(() => _sort = s),
            itemBuilder: (_) => [
              for (final s in SortBy.values)
                PopupMenuItem(
                  value: s,
                  child: Row(children: [
                    Icon(s.icon, size: 20),
                    const SizedBox(width: 12),
                    Text(s.label),
                  ]),
                ),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                children: [
                  Icon(Icons.swap_vert_rounded,
                      size: 20, color: theme.colorScheme.primary),
                  const SizedBox(width: 4),
                  Text(_sort.label,
                      style: theme.textTheme.labelLarge
                          ?.copyWith(color: theme.colorScheme.primary)),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: _grid ? 'List view' : 'Grid view',
            onPressed: () => setState(() => _grid = !_grid),
            icon: Icon(_grid ? Icons.view_list_rounded : Icons.grid_view_rounded),
          ),
        ],
      ),
    );
  }

  List<Widget> _content(BuildContext context, CountriesProvider provider,
      List<Country> all, List<Country> visible) {
    if (all.isEmpty) {
      if (provider.isLoading) {
        return const [SliverToBoxAdapter(child: SkeletonList())];
      }
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(
            icon: Icons.cloud_off_rounded,
            title: 'Couldn\'t load countries',
            message: provider.error ?? 'Something went wrong.',
            actionLabel: 'Try again',
            onAction: provider.refresh,
          ),
        ),
      ];
    }

    if (visible.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(
            icon: Icons.travel_explore_rounded,
            title: 'No countries found',
            message: 'Try a different search or remove some filters.',
            actionLabel: 'Clear search & filters',
            onAction: _clearAll,
          ),
        ),
      ];
    }

    if (_sort != SortBy.name) {
      return [_items(visible, ranked: true)];
    }

    final groups = <String, List<Country>>{};
    for (final c in visible) {
      groups.putIfAbsent(c.name[0].toUpperCase(), () => []).add(c);
    }
    return [
      for (final entry in groups.entries)
        SliverMainAxisGroup(slivers: [
          PinnedHeaderSliver(child: _LetterHeader(entry.key)),
          _items(entry.value),
        ]),
    ];
  }

  Widget _items(List<Country> countries, {bool ranked = false}) {
    String? trailing(Country c) {
      if (!ranked) return null;
      return switch (_sort) {
        SortBy.population => Format.compact(c.population),
        SortBy.area =>
          c.areaKm2 == null ? null : '${Format.compact(c.areaKm2!)} km²',
        SortBy.name => null,
      };
    }

    if (_grid) {
      return SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        sliver: SliverGrid.builder(
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 220,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.05,
          ),
          itemCount: countries.length,
          itemBuilder: (context, i) => CountryGridCard(
            country: countries[i],
            onTap: () => openCountry(context, countries[i]),
          ),
        ),
      );
    }
    return SliverList.builder(
      itemCount: countries.length,
      itemBuilder: (context, i) => CountryTile(
        country: countries[i],
        trailingValue: trailing(countries[i]),
        onTap: () => openCountry(context, countries[i]),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final int countryCount;
  final VoidCallback? onSurprise;

  const _Header({required this.countryCount, required this.onSurprise});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final themeProvider = context.watch<ThemeProvider>();
    final dark = themeProvider.isDark(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 8, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(children: [
                    const TextSpan(text: 'Explore'),
                    TextSpan(
                        text: '.', style: TextStyle(color: scheme.tertiary)),
                  ]),
                  style: theme.textTheme.displaySmall,
                ),
                const SizedBox(height: 2),
                Text(
                  countryCount == 0
                      ? 'Discover the world, one country at a time'
                      : '$countryCount countries and territories',
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Surprise me',
            onPressed: onSurprise,
            icon: const Icon(Icons.casino_outlined),
          ),
          IconButton(
            tooltip: dark ? 'Light mode' : 'Dark mode',
            onPressed: () => themeProvider
                .setMode(dark ? ThemeMode.light : ThemeMode.dark),
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (child, anim) =>
                  RotationTransition(turns: anim, child: child),
              child: Icon(
                dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                key: ValueKey(dark),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LetterHeader extends StatelessWidget {
  final String letter;
  const _LetterHeader(this.letter);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      color: theme.colorScheme.surface,
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
      child: Text(
        letter,
        style: theme.textTheme.titleMedium?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
