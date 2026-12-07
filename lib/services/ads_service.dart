import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdsService {
  AdsService._();

  static final AdsService instance = AdsService._();

  final ValueNotifier<bool> adsReady = ValueNotifier<bool>(false);
  Future<void>? _initialization;
  int _wallpapersApplied = 0;
  InterstitialAd? _interstitial;
  AppOpenAd? _appOpenAd;
  bool _canRequestAds = false;
  bool _mobileAdsInitialized = false;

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

  Future<void> initialize() => _initialization ??= _initializeWithConsent();

  Future<void> _initializeWithConsent() async {
    final completed = Completer<void>();

    void finishConsentFlow() {
      unawaited(
        _initializeAdsIfAllowed().whenComplete(() {
          if (!completed.isCompleted) completed.complete();
        }),
      );
    }

    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () {
        unawaited(
          ConsentForm.loadAndShowConsentFormIfRequired((_) {
            finishConsentFlow();
          }),
        );
      },
      (_) => finishConsentFlow(),
    );

    await completed.future.timeout(
      const Duration(seconds: 12),
      onTimeout: _initializeAdsIfAllowed,
    );
  }

  Future<void> _initializeAdsIfAllowed() async {
    if (_mobileAdsInitialized) return;
    _canRequestAds = await ConsentInformation.instance.canRequestAds();
    if (!_canRequestAds) return;

    _mobileAdsInitialized = true;
    await MobileAds.instance.initialize();
    adsReady.value = true;
    _loadInterstitial();
    _loadAppOpen();
  }

  Future<void> showPrivacyOptionsForm() async {
    await ConsentForm.showPrivacyOptionsForm((_) {
      unawaited(_refreshConsentPermission());
    });
  }

  Future<void> _refreshConsentPermission() async {
    _canRequestAds = await ConsentInformation.instance.canRequestAds();
    if (_canRequestAds && !_mobileAdsInitialized) {
      await _initializeAdsIfAllowed();
    }
  }

  BannerAd? createBannerAd() {
    final id = _unitId('banner');
    if (!_canRequestAds || id.isEmpty) return null;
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
    if (!_canRequestAds || id.isEmpty) return null;
    return NativeAd(
      adUnitId: id,
      nativeTemplateStyle: NativeTemplateStyle(
        templateType: TemplateType.small,
      ),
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
    if (!_canRequestAds || id.isEmpty) return;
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
    if (!_canRequestAds || id.isEmpty) return;
    AppOpenAd.load(
      adUnitId: id,
      request: const AdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) => _appOpenAd = ad,
        onAdFailedToLoad: (_) => _appOpenAd = null,
      ),
    );
  }

  void showAppOpenAd() {
    if (!_canRequestAds) return;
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
    if (!_canRequestAds) await initialize();
    final id = _unitId('rewarded');
    if (!_canRequestAds || id.isEmpty) return;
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
    if (!_canRequestAds) await initialize();
    final id = _unitId('rewardedInterstitial');
    if (!_canRequestAds || id.isEmpty) return;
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
