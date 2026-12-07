import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../models/wallpaper.dart';
import '../models/experience_config.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.wallpapers,
    required this.categories,
    required this.favorites,
    required this.loading,
    required this.error,
    required this.onRefresh,
    required this.onOpen,
    required this.onToggleFavorite,
    this.nativeAd,
    this.nativeAdReady = false,
  });

  final String title;
  final String subtitle;
  final List<Wallpaper> wallpapers;
  final List<String> categories;
  final Set<String> favorites;
  final bool loading;
  final String? error;
  final Future<void> Function() onRefresh;
  final ValueChanged<Wallpaper> onOpen;
  final ValueChanged<Wallpaper> onToggleFavorite;
  final NativeAd? nativeAd;
  final bool nativeAdReady;

  @override
  Widget build(BuildContext context) {
    final isDiscover = title == 'Discover';
    final colors = Theme.of(context).colorScheme;
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: onRefresh,
        color: colors.primary,
        backgroundColor: colors.surface,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 15, 22, 8),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.asset(
                        'assets/brand/lumora_icon.webp',
                        width: 42,
                        height: 42,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'LUMORA',
                            style: TextStyle(
                              letterSpacing: 2.5,
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
                              color: Color(0xFFC7B9FF),
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'WALLS',
                            style: TextStyle(
                              letterSpacing: 1.8,
                              fontWeight: FontWeight.w700,
                              fontSize: 10,
                              color: Color(0xFF777D98),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Refresh wallpapers',
                      onPressed: onRefresh,
                      icon: const Icon(Icons.refresh_rounded),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 14, 22, 18),
                child: Container(
                  padding: const EdgeInsets.all(21),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(25),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color.lerp(colors.primary, colors.surface, .58)!,
                        colors.surface,
                        Color.lerp(colors.surface, colors.secondary, .24)!,
                      ],
                    ),
                    border: Border.all(color: Colors.white.withValues(alpha: .08)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .09),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: const Text(
                          'FRESH LOOKS • MADE TO INSPIRE',
                          style: TextStyle(
                            fontSize: 9,
                            letterSpacing: 1.1,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFD7CEFF),
                          ),
                        ),
                      ),
                      const SizedBox(height: 17),
                      Text(
                        isDiscover
                            ? 'Make your screen\nfeel like yours.'
                            : 'Keep the looks\nyou love close.',
                        style: const TextStyle(
                          fontSize: 28,
                          height: 1.08,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -.6,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: Color(0xFFC2C3D5),
                          fontSize: 12,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 15),
                      Row(
                        children: [
                          const Icon(
                            Icons.cloud_sync_rounded,
                            size: 15,
                            color: Color(0xFF89E4D9),
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            'New drops sync from GitHub',
                            style: TextStyle(
                              color: Color(0xFF9FE8DE),
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${wallpapers.length} WALLS',
                            style: const TextStyle(
                              color: Color(0xFFB7B1D2),
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (categories.isNotEmpty)
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 42,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    scrollDirection: Axis.horizontal,
                    itemCount: categories.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, index) => Container(
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: Colors.white.withValues(alpha: .07)),
                      ),
                      child: Text(
                        categories[index],
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFFCED0E0),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (error != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 14, 22, 0),
                  child: Text(
                    error!,
                    style: const TextStyle(
                      color: Color(0xFFF1C58B),
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            if (nativeAdReady && nativeAd != null && isDiscover)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 14, 22, 0),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      color: const Color(0xFF171A2B),
                      height: 118,
                      child: AdWidget(ad: nativeAd!),
                    ),
                  ),
                ),
              ),
            if (loading && wallpapers.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: CircularProgressIndicator(color: Color(0xFFC3B7FF)),
                ),
              )
            else if (wallpapers.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _EmptyState(
                  isDiscover: isDiscover,
                  onRefresh: onRefresh,
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
                sliver: SliverGrid(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final wallpaper = wallpapers[index];
                      return WallpaperTile(
                        wallpaper: wallpaper,
                        isFavorite: favorites.contains(wallpaper.id),
                        onTap: () => onOpen(wallpaper),
                        onFavorite: () => onToggleFavorite(wallpaper),
                      );
                    },
                    childCount: wallpapers.length,
                  ),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 13,
                    crossAxisSpacing: 13,
                    childAspectRatio: .68,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class WallpaperTile extends StatelessWidget {
  const WallpaperTile({
    super.key,
    required this.wallpaper,
    required this.isFavorite,
    required this.onTap,
    required this.onFavorite,
  });

  final Wallpaper wallpaper;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback onFavorite;

  @override
  Widget build(BuildContext context) {
    final imageUrl = wallpaper.thumbnailUrl ?? wallpaper.imageUrl;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final style = theme.extension<AppStyleTokens>();
    final radius = style?.cardRadius ?? 19.0;
    final glass = style?.tileStyle == 'glass';
    return Material(
      color: glass ? colors.surface.withValues(alpha: .82) : colors.surface,
      borderRadius: BorderRadius.circular(radius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Hero(
              tag: 'wallpaper-${wallpaper.id}',
              child: CachedNetworkImage(
                imageUrl: imageUrl,
                fit: BoxFit.cover,
                placeholder: (_, __) => const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [colors.surfaceContainerHighest, colors.surface],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                ),
                errorWidget: (_, __, ___) => const Center(
                  child: Icon(Icons.image_not_supported_outlined, size: 28),
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                border: glass ? Border.all(color: colors.primary.withValues(alpha: .34)) : null,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Color(0xAA070914),
                  ],
                  stops: [.43, 1],
                ),
              ),
            ),
            Positioned(
              top: 9,
              right: 9,
              child: Material(
                color: const Color(0xA8000000),
                shape: const CircleBorder(),
                child: IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: onFavorite,
                  icon: Icon(
                    isFavorite
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    size: 18,
                    color: isFavorite
                        ? const Color(0xFFFF8DAA)
                        : Colors.white,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 12,
              right: 10,
              bottom: 12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    wallpaper.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    wallpaper.category.toUpperCase(),
                    style: const TextStyle(
                      letterSpacing: 1,
                      color: Color(0xFFD1CCE7),
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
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

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.isDiscover,
    required this.onRefresh,
  });

  final bool isDiscover;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 38, vertical: 18),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                border: Border.all(color: Theme.of(context).colorScheme.primary.withValues(alpha: .45)),
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: Theme.of(context).colorScheme.primary,
                size: 38,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              isDiscover
                  ? 'Your first wallpaper drop is on its way'
                  : 'Nothing saved yet',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              isDiscover
                  ? 'New wallpapers added to the GitHub catalogue will appear here automatically. No app reinstall needed.'
                  : 'Tap the heart on any wallpaper to keep it here.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF9DA2B8),
                height: 1.5,
                fontSize: 12,
              ),
            ),
            if (isDiscover) ...[
              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh_rounded, size: 17),
                label: const Text('Check for new drops'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
