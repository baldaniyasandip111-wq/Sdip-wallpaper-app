import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdsService {
  AdsService._();

  static final AdsService instance = AdsService._();

  int _wallpapersApplied = 0;
  InterstitialAd? _interstitial;
  AppOpenAd? _appOpenAd;
  bool _initialised = false;

  String _unitId(String format) {
    if (kDebugMode) {
      return switch (format) {
        'banner' => 'ca-app-pub-3940256099942544/9214589741',
        'interstitial' => 'ca-app-pub-3940256099942544/1033173712',
        'rewarded' => 'ca-app-pub-3940256099942544/5224354917',
        'native' => 'ca-app-pub-3940256099942544/2247696110',
        'rewardedInterstitial' => 'ca-app-pub-3940256099942544/5354046379',
        'appOpen' => 'ca-app-pub-3940256099942544/9257395921',
        _ => '',
      };
    }

    return switch (format) {
      'banner' => const String.fromEnvironment('ADMOB_BANNER_ID'),
      'interstitial' => const String.fromEnvironment('ADMOB_INTERSTITIAL_ID'),
      'rewarded' => const String.fromEnvironment('ADMOB_REWARDED_ID'),
      'native' => const String.fromEnvironment('ADMOB_NATIVE_ID'),
      'rewardedInterstitial' =>
        const String.fromEnvironment('ADMOB_REWARDED_INTERSTITIAL_ID'),
      'appOpen' => const String.fromEnvironment('ADMOB_APP_OPEN_ID'),
      _ => '',
    };
  }

  Future<void> initialize() async {
    if (_initialised) return;
    _initialised = true;
    await MobileAds.instance.initialize();
    _loadInterstitial();
    _loadAppOpen();
  }

  BannerAd? createBannerAd() {
    final id = _unitId('banner');
    if (id.isEmpty) return null;
    return BannerAd(
      adUnitId: id,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdFailedToLoad: (ad, error) => ad.dispose(),
      ),
    );
  }

  NativeAd? createNativeAd({
    required VoidCallback onLoaded,
    required VoidCallback onFailed,
  }) {
    final id = _unitId('native');
    if (id.isEmpty) return null;
    return NativeAd(
      adUnitId: id,
      factoryId: 'lumoraNative',
      request: const AdRequest(),
      listener: NativeAdListener(
        onAdLoaded: (_) => onLoaded(),
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          onFailed();
        },
      ),
    );
  }

  void _loadInterstitial() {
    final id = _unitId('interstitial');
    if (id.isEmpty) return;
    InterstitialAd.load(
      adUnitId: id,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _interstitial = ad,
        onAdFailedToLoad: (_) => _interstitial = null,
      ),
    );
  }

  void onWallpaperApplied() {
    _wallpapersApplied++;
    if (_wallpapersApplied < 4) return;
    _wallpapersApplied = 0;
    final ad = _interstitial;
    _interstitial = null;
    if (ad == null) {
      _loadInterstitial();
      return;
    }
    ad.fullScreenContentCallback =
        FullScreenContentCallback<InterstitialAd>(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _loadInterstitial();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _loadInterstitial();
      },
    );
    ad.show();
  }

  void _loadAppOpen() {
    final id = _unitId('appOpen');
    if (id.isEmpty) return;
    AppOpenAd.load(
      adUnitId: id,
      request: const AdRequest(),
      appOpenAdLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) => _appOpenAd = ad,
        onAdFailedToLoad: (_) => _appOpenAd = null,
      ),
    );
  }

  void showAppOpenAd() {
    final ad = _appOpenAd;
    if (ad == null) {
      _loadAppOpen();
      return;
    }
    _appOpenAd = null;
    ad.fullScreenContentCallback = FullScreenContentCallback<AppOpenAd>(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _loadAppOpen();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _loadAppOpen();
      },
    );
    ad.show();
  }

  Future<void> showRewardedAd({required VoidCallback onRewardEarned}) async {
    final id = _unitId('rewarded');
    if (id.isEmpty) return;
    await RewardedAd.load(
      adUnitId: id,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          ad.fullScreenContentCallback =
              FullScreenContentCallback<RewardedAd>(
            onAdDismissedFullScreenContent: (ad) => ad.dispose(),
            onAdFailedToShowFullScreenContent: (ad, error) => ad.dispose(),
          );
          ad.show(
            onUserEarnedReward: (ad, reward) => onRewardEarned(),
          );
        },
        onAdFailedToLoad: (_) {},
      ),
    );
  }

  Future<void> showRewardedInterstitial({
    required VoidCallback onRewardEarned,
  }) async {
    final id = _unitId('rewardedInterstitial');
    if (id.isEmpty) return;
    await RewardedInterstitialAd.load(
      adUnitId: id,
      request: const AdRequest(),
      rewardedInterstitialAdLoadCallback:
          RewardedInterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          ad.fullScreenContentCallback =
              FullScreenContentCallback<RewardedInterstitialAd>(
            onAdDismissedFullScreenContent: (ad) => ad.dispose(),
            onAdFailedToShowFullScreenContent: (ad, error) => ad.dispose(),
          );
          ad.show(
            onUserEarnedReward: (ad, reward) => onRewardEarned(),
          );
        },
        onAdFailedToLoad: (_) {},
      ),
    );
  }
}
