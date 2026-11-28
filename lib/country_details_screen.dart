import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'countries_provider.dart';
import 'country.dart';
import 'format.dart';
import 'widgets.dart';

class CountryDetailsScreen extends StatelessWidget {
  final Country country;

  const CountryDetailsScreen({super.key, required this.country});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final provider = context.watch<CountriesProvider>();
    final neighbours = country.borders
        .map(provider.byAlpha3)
        .whereType<Country>()
        .toList();

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 300,
            backgroundColor: scheme.surface,
            title: _CollapsedTitle(country.name),
            actions: [
              FavoriteButton(country: country, size: 24),
              IconButton(
                tooltip: 'Copy summary',
                icon: const Icon(Icons.copy_rounded),
                onPressed: () => _copySummary(context),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              collapseMode: CollapseMode.parallax,
              background: _FlagHeader(country: country),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(country.name, style: theme.textTheme.headlineMedium),
                  if (country.officialName.isNotEmpty &&
                      country.officialName != country.name)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(country.officialName,
                          style: theme.textTheme.bodyLarge
                              ?.copyWith(color: scheme.onSurfaceVariant)),
                    ),
                  const SizedBox(height: 12),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    _Tag(icon: Icons.public_rounded, label: country.continent),
                    if (country.code.isNotEmpty)
                      _Tag(icon: Icons.tag_rounded, label: country.code),
                    if (country.unMember)
                      const _Tag(
                          icon: Icons.verified_rounded, label: 'UN member'),
                    if (!country.sovereign)
                      const _Tag(icon: Icons.flag_circle_outlined,
                          label: 'Territory'),
                    if (country.landlocked == true)
                      const _Tag(icon: Icons.terrain_rounded,
                          label: 'Landlocked'),
                  ]),
                  if (country.shortDescription != null) ...[
                    const SizedBox(height: 20),
                    _About(
                      short: country.shortDescription!,
                      long: country.longDescription,
                    ),
                  ],
                  const SizedBox(height: 24),
                  _StatsGrid(country: country),
                  const SizedBox(height: 28),
                  _Section(title: 'Overview', children: [
                    _InfoRow(Icons.location_city_rounded, 'Capital',
                        country.capital ?? 'No capital'),
                    _InfoRow(
                        Icons.map_outlined,
                        'Region',
                        [country.region, if (country.subregion != null)
                          country.subregion!].join(' · ')),
                    if (country.governmentType != null)
                      _InfoRow(Icons.account_balance_rounded, 'Government',
                          country.governmentType!),
                    if (country.headOfState != null)
                      _InfoRow(Icons.person_rounded, 'Head of state',
                          country.headOfState!),
                    if (country.demonym != null)
                      _InfoRow(Icons.badge_outlined, 'People',
                          country.demonym!),
                  ]),
                  _Section(title: 'Culture & money', children: [
                    _InfoRow(Icons.translate_rounded, 'Languages',
                        _join(country.languages)),
                    _InfoRow(Icons.payments_outlined, 'Currencies',
                        _join(country.currencies)),
                  ]),
                  _Section(title: 'Practical info', children: [
                    if (country.callingCodes.isNotEmpty)
                      _InfoRow(Icons.call_rounded, 'Calling code',
                          country.callingCodes.map((c) => '+$c').join(', ')),
                    if (country.tlds.isNotEmpty)
                      _InfoRow(Icons.language_rounded, 'Internet domain',
                          country.tlds.join(', ')),
                    if (country.drivingSide != null)
                      _InfoRow(Icons.directions_car_rounded, 'Drives on the',
                          '${country.drivingSide!} side'),
                    _InfoRow(Icons.schedule_rounded, 'Time zones',
                        _join(country.timezones)),
                    if (country.alpha3.isNotEmpty)
                      _InfoRow(Icons.qr_code_rounded, 'ISO codes',
                          [country.code, country.alpha3]
                              .where((c) => c.isNotEmpty)
                              .join(' / ')),
                  ]),
                  if (neighbours.isNotEmpty)
                    _Section(
                      title: 'Neighbours (${neighbours.length})',
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final n in neighbours)
                                ActionChip(
                                  avatar: FlagImage(
                                      country: n,
                                      width: 24,
                                      height: 16,
                                      radius: 3),
                                  label: Text(n.name),
                                  onPressed: () => openCountry(context, n),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 8),
                  Center(
                    child: Text('Data: REST Countries',
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: scheme.outline)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _join(List<String> values) =>
      values.isEmpty ? 'N/A' : values.join(', ');

  void _copySummary(BuildContext context) {
    final text = [
      '${country.name} (${country.officialName})',
      'Capital: ${country.capital ?? 'None'}',
      'Population: ${Format.grouped(country.population)}',
      'Continent: ${country.continent}',
      'Languages: ${_join(country.languages)}',
      'Currencies: ${_join(country.currencies)}',
    ].join('\n');
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(
        content: Text('Country summary copied'),
        behavior: SnackBarBehavior.floating,
      ));
  }
}

class _FlagHeader extends StatelessWidget {
  final Country country;
  const _FlagHeader({required this.country});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [scheme.primaryContainer, scheme.surface],
        ),
      ),
      alignment: Alignment.center,
      padding: const EdgeInsets.fromLTRB(32, 96, 32, 24),
      child: LayoutBuilder(builder: (context, c) {
        final width = c.maxWidth.clamp(0.0, 320.0);
        final height = (width * 2 / 3).clamp(0.0, c.maxHeight);
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.18),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Hero(
            tag: 'flag-${country.id}',
            child: FlagImage(
              country: country,
              width: height * 3 / 2,
              height: height,
              radius: 16,
            ),
          ),
        );
      }),
    );
  }
}

class _Tag extends StatelessWidget {
  final IconData icon;
  final String label;
  const _Tag({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 16, color: scheme.onSecondaryContainer),
        const SizedBox(width: 6),
        Text(label,
            style: TextStyle(
                color: scheme.onSecondaryContainer,
                fontWeight: FontWeight.w600,
                fontSize: 13)),
      ]),
    );
  }
}

class _About extends StatefulWidget {
  final String short;
  final String? long;
  const _About({required this.short, this.long});

  @override
  State<_About> createState() => _AboutState();
}

class _AboutState extends State<_About> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canExpand = widget.long != null && widget.long != widget.short;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          alignment: Alignment.topCenter,
          child: Text(
            _expanded ? '${widget.short} ${widget.long}' : widget.short,
            style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
          ),
        ),
        if (canExpand)
          TextButton(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: () => setState(() => _expanded = !_expanded),
            child: Text(_expanded ? 'Show less' : 'Read more'),
          ),
      ],
    );
  }
}

class _StatsGrid extends StatelessWidget {
  final Country country;
  const _StatsGrid({required this.country});

  @override
  Widget build(BuildContext context) {
    final stats = [
      (Icons.groups_rounded, 'Population', Format.compact(country.population),
          Format.grouped(country.population)),
      (
        Icons.straighten_rounded,
        'Area',
        country.areaKm2 == null ? '—' : '${Format.compact(country.areaKm2!)} km²',
        country.areaKm2 == null ? '' : '${Format.grouped(country.areaKm2!)} km²'
      ),
      (
        Icons.density_medium_rounded,
        'Density',
        country.density == null
            ? '—'
            : '${Format.grouped(country.density!)} /km²',
        'people per km²'
      ),
      (Icons.schedule_rounded, 'Time zones', '${country.timezones.length}',
          country.timezones.isEmpty ? '' : country.timezones.first),
    ];

    return LayoutBuilder(builder: (context, c) {
      final columns = c.maxWidth > 600 ? 4 : 2;
      final width = (c.maxWidth - 12 * (columns - 1)) / columns;
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final (icon, label, value, detail) in stats)
            SizedBox(
              width: width,
              child: _StatCard(
                  icon: icon, label: label, value: value, detail: detail),
            ),
        ],
      );
    });
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String detail;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.detail,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 20, color: scheme.onPrimaryContainer),
            ),
            const SizedBox(height: 12),
            Text(label,
                style: theme.textTheme.labelMedium
                    ?.copyWith(color: scheme.onSurfaceVariant)),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value, style: theme.textTheme.titleLarge),
            ),
            Text(detail,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _Section({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: Text(title, style: theme.textTheme.titleMedium),
          ),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0) const Divider(indent: 56),
                  children[i],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoRow(this.icon, this.label, this.value);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: scheme.primary),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: theme.textTheme.labelMedium
                        ?.copyWith(color: scheme.onSurfaceVariant)),
                const SizedBox(height: 2),
                Text(value, style: theme.textTheme.bodyLarge),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// App bar title that only fades in once the big header has scrolled away.
class _CollapsedTitle extends StatelessWidget {
  final String text;
  const _CollapsedTitle(this.text);

  @override
  Widget build(BuildContext context) {
    final settings =
        context.dependOnInheritedWidgetOfExactType<FlexibleSpaceBarSettings>();
    var visible = true;
    if (settings != null) {
      final range = settings.maxExtent - settings.minExtent;
      visible = range <= 0 ||
          (settings.currentExtent - settings.minExtent) / range < 0.15;
    }
    return AnimatedOpacity(
      opacity: visible ? 1 : 0,
      duration: const Duration(milliseconds: 200),
      child: Text(text),
    );
  }
}
