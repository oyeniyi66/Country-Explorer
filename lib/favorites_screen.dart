import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'countries_provider.dart';
import 'favorites_provider.dart';
import 'widgets.dart';

/// The Favourites tab: countries the user has saved.
class FavoritesScreen extends StatelessWidget {
  final VoidCallback? onExplore;

  const FavoritesScreen({super.key, this.onExplore});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ids = context.watch<FavoritesProvider>().ids;
    final favorites = context
        .watch<CountriesProvider>()
        .countries
        .where((c) => ids.contains(c.id))
        .toList();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Favourites', style: theme.textTheme.displaySmall),
                    const SizedBox(height: 2),
                    Text(
                      favorites.isEmpty
                          ? 'Your saved countries will appear here'
                          : '${favorites.length} saved',
                      style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ),
            if (favorites.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: Icons.favorite_border_rounded,
                  title: 'No favourites yet',
                  message:
                      'Tap the heart on any country to save it here for later.',
                  actionLabel: onExplore == null ? null : 'Explore countries',
                  onAction: onExplore,
                ),
              )
            else
              SliverList.builder(
                itemCount: favorites.length,
                itemBuilder: (context, i) => CountryTile(
                  country: favorites[i],
                  onTap: () => openCountry(context, favorites[i]),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
    );
  }
}
