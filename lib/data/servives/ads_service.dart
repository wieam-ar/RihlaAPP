import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ════════════════════════════════════════════════════════════
//  AD UNIT IDS
// ════════════════════════════════════════════════════════════
abstract final class AdIds {
  // Google's official TEST ad unit ids — safe to use during development.
  static const _testBannerAndroid = 'ca-app-pub-3940256099942544/6300978111';
  static const _testBannerIOS = 'ca-app-pub-3940256099942544/2934735716';
  static const _testAdaptiveBannerAndroid =
      'ca-app-pub-3940256099942544/9214589741';
  static const _testAdaptiveBannerIOS =
      'ca-app-pub-3940256099942544/2435281174';
  static const _testInterstitialAndroid =
      'ca-app-pub-3940256099942544/1033173712';
  static const _testInterstitialIOS =
      'ca-app-pub-3940256099942544/4411468910';
  static const _testNativeAndroid = 'ca-app-pub-3940256099942544/2247696110';
  static const _testNativeIOS = 'ca-app-pub-3940256099942544/3986624511';
  static const _testRewardedAndroid =
      'ca-app-pub-3940256099942544/5224354917';
  static const _testRewardedIOS = 'ca-app-pub-3940256099942544/1712485313';
  static const _testAppOpenAndroid = 'ca-app-pub-3940256099942544/9257395921';
  static const _testAppOpenIOS = 'ca-app-pub-3940256099942544/5575463023';

  // Real Rihla App ad unit ids (from AdMob console).
  static const _prodBannerAndroid = 'ca-app-pub-8179313379582779/2350853163';
  static const _prodAdaptiveBannerAndroid =
      'ca-app-pub-XXXXXXXXXXXXXXXX/AAAAAAAAAA';
  static const _prodInterstitialAndroid =
      'ca-app-pub-XXXXXXXXXXXXXXXX/CCCCCCCCCC';
  static const _prodNativeAndroid = 'ca-app-pub-XXXXXXXXXXXXXXXX/NNNNNNNNNN';
  static const _prodRewardedAndroid = 'ca-app-pub-XXXXXXXXXXXXXXXX/RRRRRRRRRR';
  static const _prodAppOpenAndroid = 'ca-app-pub-XXXXXXXXXXXXXXXX/PPPPPPPPPP';

  static const _prodBannerIOS = 'ca-app-pub-XXXXXXXXXXXXXXXX/BBBBBBBBBB';
  static const _prodAdaptiveBannerIOS = 'ca-app-pub-XXXXXXXXXXXXXXXX/EEEEEEEEEE';
  static const _prodInterstitialIOS = 'ca-app-pub-XXXXXXXXXXXXXXXX/DDDDDDDDDD';
  static const _prodNativeIOS = 'ca-app-pub-XXXXXXXXXXXXXXXX/FFFFFFFFFFFF';
  static const _prodRewardedIOS = 'ca-app-pub-XXXXXXXXXXXXXXXX/GGGGGGGGGG';
  static const _prodAppOpenIOS = 'ca-app-pub-XXXXXXXXXXXXXXXX/HHHHHHHHHH';

  /// Flip to true ONLY after adding the real production ids above,
  /// and after AdMob account review/approval.
  static const bool useRealAds = false;

  static String _pick({
    required String androidTest,
    required String iosTest,
    required String androidProd,
    required String iosProd,
  }) {
    if (kIsWeb) return '';
    if (Platform.isAndroid) return useRealAds ? androidProd : androidTest;
    if (Platform.isIOS) return useRealAds ? iosProd : iosTest;
    return '';
  }

  static String get banner => _pick(
        androidTest: _testBannerAndroid,
        iosTest: _testBannerIOS,
        androidProd: _prodBannerAndroid,
        iosProd: _prodBannerIOS,
      );

  static String get adaptiveBanner => _pick(
        androidTest: _testAdaptiveBannerAndroid,
        iosTest: _testAdaptiveBannerIOS,
        androidProd: _prodAdaptiveBannerAndroid,
        iosProd: _prodAdaptiveBannerIOS,
      );

  static String get interstitial => _pick(
        androidTest: _testInterstitialAndroid,
        iosTest: _testInterstitialIOS,
        androidProd: _prodInterstitialAndroid,
        iosProd: _prodInterstitialIOS,
      );

  static String get native => _pick(
        androidTest: _testNativeAndroid,
        iosTest: _testNativeIOS,
        androidProd: _prodNativeAndroid,
        iosProd: _prodNativeIOS,
      );

  static String get rewarded => _pick(
        androidTest: _testRewardedAndroid,
        iosTest: _testRewardedIOS,
        androidProd: _prodRewardedAndroid,
        iosProd: _prodRewardedIOS,
      );

  static String get appOpen => _pick(
        androidTest: _testAppOpenAndroid,
        iosTest: _testAppOpenIOS,
        androidProd: _prodAppOpenAndroid,
        iosProd: _prodAppOpenIOS,
      );
}

// ════════════════════════════════════════════════════════════
//  CORE SERVICE
// ════════════════════════════════════════════════════════════
class AdsService {
  AdsService._();

  static bool _initialized = false;

  static Future<void> init() async {
    if (kIsWeb) return;
    if (_initialized) return;
    await MobileAds.instance.initialize();
    _initialized = true;
  }

  static bool get isSupported =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);
}

// ════════════════════════════════════════════════════════════
//  ADS-FREE MODE (unlocked via rewarded ad)
// ════════════════════════════════════════════════════════════
/// Users can watch a rewarded ad to remove ads for a few hours.
/// This keeps users happy (retention) while monetising them anyway,
/// because rewarded ads have the highest eCPM of all formats.
class AdsFreeManager {
  AdsFreeManager._();
  static final AdsFreeManager instance = AdsFreeManager._();

  static const _prefsKey = 'ads_free_until_ms';

  int _untilMs = 0;

  bool get isActive =>
      _untilMs > DateTime.now().millisecondsSinceEpoch;

  DateTime? get until =>
      _untilMs <= 0 ? null : DateTime.fromMillisecondsSinceEpoch(_untilMs);

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _untilMs = prefs.getInt(_prefsKey) ?? 0;
    } catch (_) {
      _untilMs = 0;
    }
  }

  Future<void> grantHours(int hours) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final base = _untilMs > now ? _untilMs : now;
    _untilMs = base + hours * 60 * 60 * 1000;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_prefsKey, _untilMs);
    } catch (_) {}
  }
}

// ════════════════════════════════════════════════════════════
//  FULL-SCREEN AD GUARD (prevents two full-screen ads overlapping)
// ════════════════════════════════════════════════════════════
class _FullScreenAdGuard {
  static bool showing = false;
}

// ════════════════════════════════════════════════════════════
//  BANNER AD (classic 320x50)
// ════════════════════════════════════════════════════════════
class BannerAdWidget extends StatefulWidget {
  const BannerAdWidget({super.key});

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;

  @override
  void initState() {
    super.initState();
    if (AdsService.isSupported && !AdsFreeManager.instance.isActive) {
      _loadAd();
    }
  }

  void _loadAd() {
    final adUnitId = AdIds.banner;
    if (adUnitId.isEmpty) return;

    _bannerAd = BannerAd(
      adUnitId: adUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (!mounted) {
            ad.dispose();
            return;
          }
          setState(() => _isLoaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('BannerAd failed to load: $error');
          ad.dispose();
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!AdsService.isSupported || AdsFreeManager.instance.isActive) {
      return const SizedBox.shrink();
    }
    if (!_isLoaded || _bannerAd == null) {
      return const SizedBox(height: 50);
    }
    return Container(
      alignment: Alignment.center,
      width: _bannerAd!.size.width.toDouble(),
      height: _bannerAd!.size.height.toDouble(),
      child: AdWidget(ad: _bannerAd!),
    );
  }
}

// ════════════════════════════════════════════════════════════
//  ANCHORED ADAPTIVE BANNER (full-width, Google-optimised height,
//  higher CTR + revenue than the fixed 320x50 banner)
// ════════════════════════════════════════════════════════════
class AdaptiveBannerAdWidget extends StatefulWidget {
  const AdaptiveBannerAdWidget({super.key});

  @override
  State<AdaptiveBannerAdWidget> createState() => _AdaptiveBannerAdWidgetState();
}

class _AdaptiveBannerAdWidgetState extends State<AdaptiveBannerAdWidget> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;
  double _height = 50;

  @override
  void initState() {
    super.initState();
    if (AdsService.isSupported && !AdsFreeManager.instance.isActive) {
      _loadAd();
    }
  }

  Future<void> _loadAd() async {
    final adUnitId = AdIds.adaptiveBanner;
    if (adUnitId.isEmpty) return;

    // Screen width in logical pixels.
    final view = WidgetsBinding.instance.platformDispatcher.views.first;
    final width = (view.physicalSize.width / view.devicePixelRatio).truncate();

    final size = await AdSize.getLargeAnchoredAdaptiveBannerAdSize(width);
    if (size == null) return;
    if (!mounted) return;

    final ad = BannerAd(
      adUnitId: adUnitId,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (!mounted) {
            ad.dispose();
            return;
          }
          setState(() {
            _bannerAd = ad as BannerAd;
            _height = _bannerAd!.size.height.toDouble();
            _isLoaded = true;
          });
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('AdaptiveBanner failed to load: $error');
          ad.dispose();
        },
      ),
    );
    _bannerAd = ad;
    await ad.load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!AdsService.isSupported || AdsFreeManager.instance.isActive) {
      return const SizedBox.shrink();
    }
    if (!_isLoaded || _bannerAd == null) {
      return const SizedBox(height: 50);
    }
    return Container(
      alignment: Alignment.center,
      width: _bannerAd!.size.width.toDouble(),
      height: _height,
      child: AdWidget(ad: _bannerAd!),
    );
  }
}

// ════════════════════════════════════════════════════════════
//  NATIVE AD (blends into the UI — highest engagement & eCPM)
// ════════════════════════════════════════════════════════════
class NativeAdWidget extends StatefulWidget {
  const NativeAdWidget({super.key, this.templateType = TemplateType.small});

  final TemplateType templateType;

  @override
  State<NativeAdWidget> createState() => _NativeAdWidgetState();
}

class _NativeAdWidgetState extends State<NativeAdWidget> {
  NativeAd? _nativeAd;
  bool _isLoaded = false;

  @override
  void initState() {
    super.initState();
    if (AdsService.isSupported && !AdsFreeManager.instance.isActive) {
      _loadAd();
    }
  }

  void _loadAd() {
    final adUnitId = AdIds.native;
    if (adUnitId.isEmpty) return;

    _nativeAd = NativeAd(
      adUnitId: adUnitId,
      request: const AdRequest(),
      listener: NativeAdListener(
        onAdLoaded: (ad) {
          if (!mounted) {
            ad.dispose();
            return;
          }
          setState(() => _isLoaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('NativeAd failed to load: $error');
          ad.dispose();
        },
      ),
      nativeTemplateStyle: NativeTemplateStyle(
        templateType: widget.templateType,
        mainBackgroundColor: const Color(0xFFFFFFFF),
        cornerRadius: 16.0,
        primaryTextStyle: NativeTemplateTextStyle(
          size: 16,
          textColor: const Color(0xFF1A1A1A),
          backgroundColor: Colors.transparent,
          style: NativeTemplateFontStyle.bold,
        ),
        secondaryTextStyle: NativeTemplateTextStyle(
          size: 12,
          textColor: const Color(0xFF5A6B65),
          backgroundColor: Colors.transparent,
        ),
        callToActionTextStyle: NativeTemplateTextStyle(
          size: 14,
          textColor: Colors.white,
          backgroundColor: const Color(0xFF1C5340),
          style: NativeTemplateFontStyle.bold,
        ),
      ),
    )..load();
  }

  @override
  void dispose() {
    _nativeAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!AdsService.isSupported || AdsFreeManager.instance.isActive) {
      return const SizedBox.shrink();
    }
    final height = widget.templateType == TemplateType.medium ? 335.0 : 100.0;
    if (!_isLoaded || _nativeAd == null) {
      return const SizedBox.shrink();
    }
    return Container(
      height: height,
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: AdWidget(ad: _nativeAd!),
    );
  }
}

// ════════════════════════════════════════════════════════════
//  INTERSTITIAL (Full Page Ads) - Frequency increased for ToDo & Pomodoro
// ════════════════════════════════════════════════════════════
class InterstitialAdManager {
  InterstitialAdManager._();
  static final InterstitialAdManager instance = InterstitialAdManager._();

  InterstitialAd? _ad;
  int _navigationCount = 0;
  bool _isLoading = false;

  /// Trigger ad frequently on user interactions
  static const int showEveryNTimes = 2;

  void preload() {
    if (!AdsService.isSupported || _isLoading || _ad != null) return;
    final adUnitId = AdIds.interstitial;
    if (adUnitId.isEmpty) return;
    _isLoading = true;

    InterstitialAd.load(
      adUnitId: adUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _ad = ad;
          _isLoading = false;
        },
        onAdFailedToLoad: (error) {
          debugPrint('InterstitialAd failed to load: $error');
          _ad = null;
          _isLoading = false;
        },
      ),
    );
  }

  void showNow() {
    if (!AdsService.isSupported || AdsFreeManager.instance.isActive) return;
    if (_FullScreenAdGuard.showing) return;
    final ad = _ad;
    if (ad == null) {
      preload();
      return;
    }

    _FullScreenAdGuard.showing = true;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _ad = null;
        _FullScreenAdGuard.showing = false;
        preload();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _ad = null;
        _FullScreenAdGuard.showing = false;
        preload();
      },
    );
    ad.show();
  }

  void maybeShow() {
    if (!AdsService.isSupported || AdsFreeManager.instance.isActive) return;

    _navigationCount++;
    if (_navigationCount < showEveryNTimes) return;
    _navigationCount = 0;

    showNow();
  }
}

// ════════════════════════════════════════════════════════════
//  GLOBAL ROUTE OBSERVER — shows an interstitial automatically
//  every N screen navigations, without touching every screen.
// ════════════════════════════════════════════════════════════
class AdsRouteObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    // previousRoute == null → the very first route (Splash). Skip it.
    if (previousRoute == null) return;
    InterstitialAdManager.instance.maybeShow();
  }
}

// ════════════════════════════════════════════════════════════
//  REWARDED AD (highest eCPM — user watches, gets reward)
//  Used to unlock "ads-free mode" for a few hours.
// ════════════════════════════════════════════════════════════
class RewardedAdManager {
  RewardedAdManager._();
  static final RewardedAdManager instance = RewardedAdManager._();

  RewardedAd? _ad;
  bool _isLoading = false;

  bool get isReady => _ad != null;

  void preload() {
    if (!AdsService.isSupported || _isLoading || _ad != null) return;
    final adUnitId = AdIds.rewarded;
    if (adUnitId.isEmpty) return;
    _isLoading = true;

    RewardedAd.load(
      adUnitId: adUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _ad = ad;
          _isLoading = false;
        },
        onAdFailedToLoad: (error) {
          debugPrint('RewardedAd failed to load: $error');
          _ad = null;
          _isLoading = false;
        },
      ),
    );
  }

  void show({required void Function() onUserEarnedReward}) {
    if (!AdsService.isSupported || AdsFreeManager.instance.isActive) return;
    final ad = _ad;
    if (ad == null) {
      preload();
      return;
    }

    _FullScreenAdGuard.showing = true;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _ad = null;
        _FullScreenAdGuard.showing = false;
        preload();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _ad = null;
        _FullScreenAdGuard.showing = false;
        preload();
      },
    );
    ad.show(onUserEarnedReward: (ad, reward) => onUserEarnedReward());
  }
}

// ════════════════════════════════════════════════════════════
//  APP OPEN AD (shows when the app comes back to the foreground)
// ════════════════════════════════════════════════════════════
class AppOpenAdManager {
  AppOpenAdManager._();
  static final AppOpenAdManager instance = AppOpenAdManager._();

  AppOpenAd? _ad;
  bool _isLoading = false;
  DateTime? _lastShown;

  /// Don't annoy users: at most once every 30 minutes.
  static const _minInterval = Duration(minutes: 30);

  void preload() {
    if (!AdsService.isSupported || _isLoading || _ad != null) return;
    final adUnitId = AdIds.appOpen;
    if (adUnitId.isEmpty) return;
    _isLoading = true;

    AppOpenAd.load(
      adUnitId: adUnitId,
      request: const AdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          _ad = ad;
          _isLoading = false;
        },
        onAdFailedToLoad: (error) {
          debugPrint('AppOpenAd failed to load: $error');
          _ad = null;
          _isLoading = false;
        },
      ),
    );
  }

  void showIfAvailable() {
    if (!AdsService.isSupported || AdsFreeManager.instance.isActive) return;
    if (_FullScreenAdGuard.showing) return;
    if (_ad == null || _isLoading) return;

    final last = _lastShown;
    if (last != null && DateTime.now().difference(last) < _minInterval) {
      return;
    }

    final ad = _ad!;
    _lastShown = DateTime.now();
    _FullScreenAdGuard.showing = true;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _ad = null;
        _FullScreenAdGuard.showing = false;
        preload();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _ad = null;
        _FullScreenAdGuard.showing = false;
        preload();
      },
    );
    ad.show();
  }
}

/// Attach to `WidgetsBinding.instance.addObserver(...)` in the root widget
/// so app-open ads show whenever the user returns to the app.
class AppOpenAdLifecycleObserver with WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      AppOpenAdManager.instance.showIfAvailable();
    }
  }
}
