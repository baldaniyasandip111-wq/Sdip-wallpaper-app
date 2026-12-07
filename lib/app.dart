import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models/wallpaper.dart';
import 'screens/home_screen.dart';
import 'screens/wallpaper_detail_screen.dart';
import 'services/ads_service.dart';
import 'services/wallpaper_repository.dart';

class LumoraApp extends StatelessWidget {
  const LumoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF9B7CFF);
    return MaterialApp(
      title: 'Lumora Walls',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.dark,
          surface: const Color(0xFF111321),
        ),
        scaffoldBackgroundColor: const Color(0xFF090B16),
        fontFamily: 'Roboto',
      ),
      home: const AppShell(),
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  final WallpaperRepository _repository = WallpaperRepository();
  int _tab = 0;
  bool _loading = true;
  bool _adFree = false;
  bool _wasBackgrounded = false;
  String? _error;
  WallpaperCatalog _catalog = WallpaperCatalog.empty();
  Set<String> _favorites = <String>{};
  NativeAd? _nativeAd;
  bool _nativeAdReady = false;
  bool _nativeAdListenerAttached = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadInitialData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _nativeAd?.dispose();
    if (_nativeAdListenerAttached) {
      AdsService.instance.adsReady.removeListener(_prepareNativeAdIfNeeded);
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _wasBackgrounded = true;
    } else if (state == AppLifecycleState.resumed && _wasBackgrounded) {
      _wasBackgrounded = false;
      if (!_adFree) AdsService.instance.showAppOpenAd();
      unawaited(_refreshContent(showSpinner: false));
    }
  }

  Future<void> _loadInitialData() async {
    final preferences = await SharedPreferences.getInstance();
    final savedFavorites = preferences.getStringList('lumora_favorites') ?? [];
    final adFreeUntil = preferences.getInt('lumora_ad_free_until') ?? 0;
    if (mounted) {
      setState(() {
        _favorites = savedFavorites.toSet();
        _adFree = DateTime.now().millisecondsSinceEpoch < adFreeUntil;
      });
    }
    await _refreshContent(showSpinner: true);
  }

  Future<void> _refreshContent({required bool showSpinner}) async {
    if (showSpinner && mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final catalog = await _repository.fetchCatalog();
      if (!mounted) return;
      setState(() {
        _catalog = catalog;
        _loading = false;
        _error = null;
      });
      _prepareNativeAdIfNeeded();
    } catch (_) {
      final cached = await _repository.readCachedCatalog();
      if (!mounted) return;
      setState(() {
        _catalog = cached ?? WallpaperCatalog.empty();
        _loading = false;
        _error = cached == null
            ? 'Could not reach the wallpaper catalogue. Check your internet and try again.'
            : 'Showing the last saved catalogue. Pull down to refresh.';
      });
      _prepareNativeAdIfNeeded();
    }
  }

  void _prepareNativeAdIfNeeded() {
    if (_adFree || _catalog.wallpapers.length < 4 || _nativeAd != null) {
      return;
    }
    if (!AdsService.instance.adsReady.value) {
      if (!_nativeAdListenerAttached) {
        AdsService.instance.adsReady.addListener(_prepareNativeAdIfNeeded);
        _nativeAdListenerAttached = true;
      }
      unawaited(AdsService.instance.initialize());
      return;
    }
    if (_nativeAdListenerAttached) {
      AdsService.instance.adsReady.removeListener(_prepareNativeAdIfNeeded);
      _nativeAdListenerAttached = false;
    }
    final ad = AdsService.instance.createNativeAd(
      onLoaded: () {
        if (mounted) setState(() => _nativeAdReady = true);
      },
      onFailed: () {
        if (mounted) setState(() => _nativeAdReady = false);
      },
    );
    if (ad == null) return;
    _nativeAd = ad;
    ad.load();
  }

  Future<void> _toggleFavorite(Wallpaper wallpaper) async {
    final next = Set<String>.from(_favorites);
    if (!next.add(wallpaper.id)) next.remove(wallpaper.id);
    setState(() => _favorites = next);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList('lumora_favorites', next.toList());
  }

  Future<void> _openWallpaper(Wallpaper wallpaper) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WallpaperDetailScreen(
          wallpaper: wallpaper,
          isFavorite: _favorites.contains(wallpaper.id),
          onToggleFavorite: () => _toggleFavorite(wallpaper),
          onApplied: () {
            if (!_adFree) AdsService.instance.onWallpaperApplied();
          },
        ),
      ),
    );
  }

  Future<void> _grantAdFreeHour() async {
    final until = DateTime.now().add(const Duration(hours: 1));
    final preferences = await SharedPreferences.getInstance();
    await preferences.setInt(
      'lumora_ad_free_until',
      until.millisecondsSinceEpoch,
    );
    if (mounted) setState(() => _adFree = true);
  }

  Future<void> _showAdFreeOptions() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF171A2B),
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enjoy one hour ad-free',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              const Text(
                'Choose an optional ad. You will get one hour without in-app ads after the reward is earned.',
                style: TextStyle(color: Color(0xFFB5B8CA), height: 1.45),
              ),
              const SizedBox(height: 18),
              ListTile(
                leading: const Icon(Icons.play_circle_outline_rounded),
                title: const Text('Rewarded video'),
                subtitle: const Text('Watch when you choose'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  AdsService.instance.showRewardedAd(
                    onRewardEarned: _grantAdFreeHour,
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.slideshow_rounded),
                title: const Text('Rewarded interstitial'),
                subtitle: const Text('Optional ad with a skip choice'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  AdsService.instance.showRewardedInterstitial(
                    onRewardEarned: _grantAdFreeHour,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final saved = _catalog.wallpapers
        .where((wallpaper) => _favorites.contains(wallpaper.id))
        .toList();

    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          HomeScreen(
            title: 'Discover',
            subtitle: 'A little more you, every time you unlock.',
            wallpapers: _catalog.wallpapers,
            categories: _catalog.categories,
            favorites: _favorites,
            loading: _loading,
            error: _error,
            nativeAd: _nativeAd,
            nativeAdReady: _nativeAdReady,
            onRefresh: () => _refreshContent(showSpinner: false),
            onOpen: _openWallpaper,
            onToggleFavorite: _toggleFavorite,
          ),
          HomeScreen(
            title: 'Saved',
            subtitle: 'Your favourite looks, all in one place.',
            wallpapers: saved,
            categories: const [],
            favorites: _favorites,
            loading: false,
            error: null,
            onRefresh: () => _refreshContent(showSpinner: false),
            onOpen: _openWallpaper,
            onToggleFavorite: _toggleFavorite,
          ),
          SettingsScreen(
            adFree: _adFree,
            onGetAdFree: _showAdFreeOptions,
            onRefresh: () => _refreshContent(showSpinner: true),
          ),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!_adFree) const BannerSlot(),
          NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (index) => setState(() => _tab = index),
            backgroundColor: const Color(0xFF101222),
            indicatorColor: const Color(0xFF343052),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.explore_outlined),
                selectedIcon: Icon(Icons.explore_rounded),
                label: 'Explore',
              ),
              NavigationDestination(
                icon: Icon(Icons.bookmark_border_rounded),
                selectedIcon: Icon(Icons.bookmark_rounded),
                label: 'Saved',
              ),
              NavigationDestination(
                icon: Icon(Icons.tune_rounded),
                selectedIcon: Icon(Icons.tune_rounded),
                label: 'Settings',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class BannerSlot extends StatefulWidget {
  const BannerSlot({super.key});

  @override
  State<BannerSlot> createState() => _BannerSlotState();
}

class _BannerSlotState extends State<BannerSlot> {
  BannerAd? _banner;

  @override
  void initState() {
    super.initState();
    AdsService.instance.adsReady.addListener(_handleAdsReady);
    unawaited(AdsService.instance.initialize());
    _handleAdsReady();
  }

  void _handleAdsReady() {
    if (!AdsService.instance.adsReady.value || _banner != null) return;
    final ad = AdsService.instance.createBannerAd();
    if (ad == null) return;
    setState(() => _banner = ad);
    ad.load();
  }

  @override
  void dispose() {
    AdsService.instance.adsReady.removeListener(_handleAdsReady);
    _banner?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _banner;
    if (ad == null) return const SizedBox.shrink();
    return SizedBox(
      width: ad.size.width.toDouble(),
      height: ad.size.height.toDouble(),
      child: AdWidget(ad: ad),
    );
  }
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.adFree,
    required this.onGetAdFree,
    required this.onRefresh,
  });

  final bool adFree;
  final VoidCallback onGetAdFree;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 30),
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.asset(
                  'assets/brand/lumora_icon.webp',
                  width: 58,
                  height: 58,
                ),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lumora Walls',
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Your screen, your mood.',
                      style: TextStyle(color: Color(0xFFB5B8CA)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 30),
          const Text(
            'YOUR EXPERIENCE',
            style: TextStyle(
              letterSpacing: 1.5,
              fontSize: 11,
              color: Color(0xFF9A91CE),
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          _SettingsCard(
            icon: Icons.sync_rounded,
            title: 'Refresh wallpaper catalogue',
            subtitle: 'Check GitHub for new wallpapers without reinstalling.',
            onTap: onRefresh,
          ),
          const SizedBox(height: 10),
          _SettingsCard(
            icon: Icons.auto_awesome_rounded,
            title: 'Themes and typography',
            subtitle: 'Colour themes and font packs are planned for the next update.',
            onTap: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('More styles are coming soon.')),
            ),
          ),
          const SizedBox(height: 10),
          _SettingsCard(
            icon: Icons.privacy_tip_outlined,
            title: 'Manage privacy choices',
            subtitle: 'Review the consent options for advertising.',
            onTap: () => AdsService.instance.showPrivacyOptionsForm(),
          ),
          const SizedBox(height: 10),
          _SettingsCard(
            icon: Icons.volunteer_activism_rounded,
            title: adFree ? 'Ad-free hour active' : 'Enjoy one hour ad-free',
            subtitle: adFree
                ? 'Thanks for supporting Lumora.'
                : 'Choose an optional rewarded ad. No payment required.',
            onTap: adFree ? null : onGetAdFree,
          ),
          const SizedBox(height: 30),
          const Text(
            'ABOUT',
            style: TextStyle(
              letterSpacing: 1.5,
              fontSize: 11,
              color: Color(0xFF9A91CE),
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Lumora Walls is built to receive new wallpaper drops from its GitHub catalogue. The app itself does not need an update for catalogue changes.',
            style: TextStyle(color: Color(0xFFB5B8CA), height: 1.55),
          ),
          const SizedBox(height: 14),
          const Text(
            'Version 1.0.0 • Build 1',
            style: TextStyle(color: Color(0xFF777C91), fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF15182A),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: const Color(0xFF292344),
          child: Icon(icon, color: const Color(0xFFC3B7FF)),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            subtitle,
            style: const TextStyle(color: Color(0xFF9DA2B8), height: 1.35),
          ),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}
