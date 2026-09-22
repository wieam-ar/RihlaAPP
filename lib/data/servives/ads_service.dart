// ════════════════════════════════════════════════════════════
//  ads_service.dart — AdMob integration (Banner + Interstitial)
//  Rihla App
// ════════════════════════════════════════════════════════════
//
// SETUP CHECKLIST:
// 1. pubspec.yaml -> dependencies:
//      google_mobile_ads: ^9.1.0
//
// 2. android/app/src/main/AndroidManifest.xml, inside <application>:
//      <meta-data
//          android:name="com.google.android.gms.ads.APPLICATION_ID"
//          android:value="ca-app-pub-XXXXXXXXXXXXXXXX~YYYYYYYYYY"/>
//
// 3. main.dart:
//      void main() async {
//        WidgetsFlutterBinding.ensureInitialized();
//        await AdsService.init(); // handles kIsWeb internally, safe to always call
//        runApp(const MyApp());
//      }
//
// 4. Replace the TEST ids below with your real ad unit ids
//    ONLY once you're ready for production (keep test ids during dev,
//    or Google can flag/ban your account for invalid traffic).
//
// NOTE: this file is safe to run on Flutter Web — every Platform.isX
// check is guarded by kIsWeb first, since dart:io Platform throws
// "Unsupported operation" on web. On web, ads simply don't render.

import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

abstract final class AdIds {
  // Google's official TEST ad unit ids — safe to use during development.
  static const _testBannerAndroid = 'ca-app-pub-3940256099942544/6300978111';
  static const _testBannerIOS = 'ca-app-pub-3940256099942544/2934735716';
  static const _testInterstitialAndroid =
      'ca-app-pub-3940256099942544/1033173712';
  static const _testInterstitialIOS =
      'ca-app-pub-3940256099942544/4411468910';

  // Real Rihla App ad unit ids (from AdMob console).
  static const _prodBannerAndroid = 'ca-app-pub-8179313379582779/2350853163';
  // TODO: you haven't created an iOS banner unit yet — add it in AdMob
  // (Apps > Add app > iOS) then paste it here if you ship on iOS.
  static const _prodBannerIOS = 'ca-app-pub-XXXXXXXXXXXXXXXX/BBBBBBBBBB';
  // TODO: create an Interstitial ad unit in AdMob (same app) and paste it
  // here — keep the test id until you do, or real ads won't load.
  static const _prodInterstitialAndroid =
      'ca-app-pub-XXXXXXXXXXXXXXXX/CCCCCCCCCC';
  static const _prodInterstitialIOS =
      'ca-app-pub-XXXXXXXXXXXXXXXX/DDDDDDDDDD';

  // Flip this to true only for release builds — and only once every
  // TODO id above is replaced with a real one.
  static const bool useRealAds = false;

  static String get banner {
    if (kIsWeb) return '';
    if (Platform.isAndroid) {
      return useRealAds ? _prodBannerAndroid : _testBannerAndroid;
    }
    if (Platform.isIOS) {
      return useRealAds ? _prodBannerIOS : _testBannerIOS;
    }
    return '';
  }

  static String get interstitial {
    if (kIsWeb) return '';
    if (Platform.isAndroid) {
      return useRealAds ? _prodInterstitialAndroid : _testInterstitialAndroid;
    }
    if (Platform.isIOS) {
      return useRealAds ? _prodInterstitialIOS : _testInterstitialIOS;
    }
    return '';
  }
}

// ════════════════════════════════════════════════════════════
//  ADS SERVICE — one-time SDK init, safe on web/Android/iOS
// ════════════════════════════════════════════════════════════
class AdsService {
  AdsService._();

  static bool _initialized = false;

  /// Call once in main(), after WidgetsFlutterBinding.ensureInitialized().
  /// No-op on web.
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
//  BANNER — reusable widget, drop it anywhere (e.g. bottom of Scaffold)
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
    if (AdsService.isSupported) {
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
    // No ads on web, or before the ad has loaded — but still reserve
    // the space so nothing jumps once it loads (mobile only).
    if (!AdsService.isSupported) {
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
//  INTERSTITIAL — show only at natural breaks (e.g. every N navigations)
// ════════════════════════════════════════════════════════════
class InterstitialAdManager {
  InterstitialAdManager._();
  static final InterstitialAdManager instance = InterstitialAdManager._();

  InterstitialAd? _ad;
  int _navigationCount = 0;

  /// How many "natural break" navigations between each ad shown.
  static const int showEveryNTimes = 4;

  void preload() {
    if (!AdsService.isSupported) return; // no-op on web / unsupported
    final adUnitId = AdIds.interstitial;
    if (adUnitId.isEmpty) return;

    InterstitialAd.load(
      adUnitId: adUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _ad = ad,
        onAdFailedToLoad: (error) {
          debugPrint('InterstitialAd failed to load: $error');
          _ad = null;
        },
      ),
    );
  }

  /// Call this at a natural transition point (e.g. leaving MonthScreen
  /// after a category is completed). Shows the ad only every
  /// [showEveryNTimes] calls, so it never feels intrusive.
  void maybeShow() {
    if (!AdsService.isSupported) return; // no-op on web / unsupported

    _navigationCount++;
    if (_navigationCount < showEveryNTimes) return;
    _navigationCount = 0;

    final ad = _ad;
    if (ad == null) {
      preload(); // wasn't ready, try again for next time
      return;
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _ad = null;
        preload(); // get the next one ready
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _ad = null;
        preload();
      },
    );
    ad.show();
  }
}

// ════════════════════════════════════════════════════════════
//  USAGE EXAMPLE — inside HomeScreen's build() method:
// ════════════════════════════════════════════════════════════
//
//  @override
//  Widget build(BuildContext context) {
//    return Scaffold(
//      backgroundColor: _T.paper,
//      body: SafeArea(child: /* ... your existing content ... */),
//      bottomNavigationBar: const SafeArea(child: BannerAdWidget()),
//    );
//  }
//
//  And in main.dart:
//      void main() async {
//        WidgetsFlutterBinding.ensureInitialized();
//        await AdsService.init();
//        InterstitialAdManager.instance.preload();
//        runApp(const MyApp());
//      }
//
//  Then, e.g. in Todolistscreen's onTapUp when navigating to MonthScreen:
//      InterstitialAdManager.instance.maybeShow();