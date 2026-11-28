import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'country.dart';
import 'country_details_screen.dart';
import 'favorites_provider.dart';
import 'format.dart';

/// A rounded, cached flag image with a placeholder for missing flags.
class FlagImage extends StatelessWidget {
  final Country country;
  final double width;
  final double height;
  final double radius;
  final BoxFit fit;

  const FlagImage({
    super.key,
    required this.country,
    required this.width,
    required this.height,
    this.radius = 8,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final placeholder = Container(
      width: width,
      height: height,
      color: scheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Icon(Icons.flag_outlined,
          size: height * 0.5, color: scheme.onSurfaceVariant),
    );

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: country.flagUrl.isEmpty
            ? placeholder
            : kIsWeb
                // The flag CDN doesn't always send CORS headers, so on the web
                // fall back to a plain <img> element when needed.
                ? Image.network(
                    country.flagUrl,
                    width: width,
                    height: height,
                    fit: fit,
                    webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                    errorBuilder: (_, __, ___) => placeholder,
                  )
                : CachedNetworkImage(
                    imageUrl: country.flagUrl,
                    width: width,
                    height: height,
                    fit: fit,
                    fadeInDuration: const Duration(milliseconds: 200),
                    placeholder: (_, __) => Container(
                      width: width,
                      height: height,
                      color: scheme.surfaceContainerHighest,
                    ),
                    errorWidget: (_, __, ___) => placeholder,
                  ),
      ),
    );
  }
}

/// Heart button that adds/removes a country from favourites.
class FavoriteButton extends StatelessWidget {
  final Country country;
  final double size;

  const FavoriteButton({super.key, required this.country, this.size = 22});

  @override
  Widget build(BuildContext context) {
    final favorites = context.watch<FavoritesProvider>();
    final isFav = favorites.isFavorite(country);
    return IconButton(
      tooltip: isFav ? 'Remove from favourites' : 'Add to favourites',
      onPressed: () => favorites.toggle(country),
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        transitionBuilder: (child, anim) =>
            ScaleTransition(scale: anim, child: child),
        child: Icon(
          isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          key: ValueKey(isFav),
          size: size,
          color: isFav
              ? Theme.of(context).colorScheme.tertiary
              : Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// A country row used in lists.
class CountryTile extends StatelessWidget {
  final Country country;
  final VoidCallback onTap;

  /// Optional value shown on the right (e.g. population when sorting by it).
  final String? trailingValue;

  const CountryTile({
    super.key,
    required this.country,
    required this.onTap,
    this.trailingValue,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
            child: Row(
              children: [
                Hero(
                  tag: 'flag-${country.id}',
                  child: FlagImage(country: country, width: 56, height: 40),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(country.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        [country.capital ?? 'No capital', country.continent]
                            .join('  ·  '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                if (trailingValue != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Text(trailingValue!,
                        style: theme.textTheme.labelLarge
                            ?.copyWith(color: scheme.primary)),
                  ),
                FavoriteButton(country: country),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A country card used in the grid view.
class CountryGridCard extends StatelessWidget {
  final Country country;
  final VoidCallback onTap;

  const CountryGridCard({super.key, required this.country, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Hero(
                tag: 'flag-${country.id}',
                child: LayoutBuilder(
                  builder: (context, c) => FlagImage(
                    country: country,
                    width: c.maxWidth,
                    height: c.maxHeight,
                    radius: 0,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 4, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(country.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700)),
                        Text(
                          '${Format.compact(country.population)} people',
                          style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  FavoriteButton(country: country, size: 20),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pulsing placeholder rows shown while countries load.
class SkeletonList extends StatefulWidget {
  final int count;
  const SkeletonList({super.key, this.count = 8});

  @override
  State<SkeletonList> createState() => _SkeletonListState();
}

class _SkeletonListState extends State<SkeletonList>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget bar(double width, double height) => Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(6),
          ),
        );

    return FadeTransition(
      opacity: Tween(begin: 0.45, end: 1.0).animate(_controller),
      child: Column(
        children: List.generate(widget.count, (_) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    bar(56, 40),
                    const SizedBox(width: 14),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        bar(140, 14),
                        const SizedBox(height: 8),
                        bar(90, 10),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// Friendly centred message with an icon and optional action.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: scheme.primaryContainer.withValues(alpha: 0.6),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 40, color: scheme.primary),
            ),
            const SizedBox(height: 20),
            Text(title,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: scheme.onSurfaceVariant)),
            if (actionLabel != null) ...[
              const SizedBox(height: 20),
              FilledButton.tonal(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Opens the details page for [country].
void openCountry(BuildContext context, Country country) {
  Navigator.of(context).push(MaterialPageRoute(
    builder: (_) => CountryDetailsScreen(country: country),
  ));
}
