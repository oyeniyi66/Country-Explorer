import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'countries_provider.dart';
import 'favorites_provider.dart';
import 'format.dart';
import 'theme_provider.dart';

/// The Settings tab: theme, data refresh and app info.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final themeProvider = context.watch<ThemeProvider>();
    final countries = context.watch<CountriesProvider>();
    final favorites = context.watch<FavoritesProvider>();

    Widget sectionTitle(String text) => Padding(
          padding: const EdgeInsets.fromLTRB(4, 24, 4, 10),
          child: Text(text, style: theme.textTheme.titleMedium),
        );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Text('Settings', style: theme.textTheme.displaySmall),
            sectionTitle('Appearance'),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(
                      value: ThemeMode.system,
                      icon: Icon(Icons.brightness_auto_rounded),
                      label: Text('System')),
                  ButtonSegment(
                      value: ThemeMode.light,
                      icon: Icon(Icons.light_mode_rounded),
                      label: Text('Light')),
                  ButtonSegment(
                      value: ThemeMode.dark,
                      icon: Icon(Icons.dark_mode_rounded),
                      label: Text('Dark')),
                ],
                selected: {themeProvider.mode},
                onSelectionChanged: (s) => themeProvider.setMode(s.first),
              ),
            ),
            sectionTitle('Data'),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(Icons.public_rounded, color: scheme.primary),
                    title: const Text('Countries loaded'),
                    trailing: Text('${countries.countries.length}',
                        style: theme.textTheme.titleMedium),
                  ),
                  const Divider(indent: 56),
                  ListTile(
                    leading:
                        Icon(Icons.favorite_rounded, color: scheme.tertiary),
                    title: const Text('Favourites'),
                    trailing: Text('${favorites.ids.length}',
                        style: theme.textTheme.titleMedium),
                  ),
                  const Divider(indent: 56),
                  ListTile(
                    leading: Icon(Icons.sync_rounded, color: scheme.primary),
                    title: const Text('Refresh data'),
                    subtitle: Text(countries.error != null
                        ? countries.error!
                        : countries.updatedAt == null
                            ? 'Not loaded yet'
                            : 'Updated ${Format.timeAgo(countries.updatedAt!)}'),
                    trailing: countries.isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.chevron_right_rounded),
                    onTap: countries.isLoading ? null : countries.refresh,
                  ),
                ],
              ),
            ),
            sectionTitle('About'),
            Card(
              child: Column(
                children: [
                  const ListTile(
                    leading: Icon(Icons.info_outline_rounded),
                    title: Text('Country Explorer'),
                    subtitle: Text('Version 1.0.0'),
                  ),
                  const Divider(indent: 56),
                  ListTile(
                    leading: const Icon(Icons.dataset_outlined),
                    title: const Text('Data source'),
                    subtitle: const Text('REST Countries API · restcountries.com'),
                    onTap: () => showLicensePage(
                      context: context,
                      applicationName: 'Country Explorer',
                      applicationVersion: '1.0.0',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
