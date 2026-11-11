import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_fonts/google_fonts.dart';

import 'core/services/crashlytics_service.dart';
import 'data/servives/ads_service.dart';
import 'features/splash/splashScreen.dart';
import 'firebase_options.dart';

void main() {
  runZonedGuarded<Future<void>>(() async {
    WidgetsFlutterBinding.ensureInitialized();

    ErrorWidget.builder = (FlutterErrorDetails details) {
      return CustomErrorApp(errorDetails: details);
    };

    bool isFirebaseInitialized = false;
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      isFirebaseInitialized = true;
      debugPrint('Firebase Core initialized successfully.');
    } catch (e) {
      debugPrint('Firebase Core initialization failed: $e');
    }

    if (isFirebaseInitialized) {
      await CrashlyticsService.instance.init();
      await CrashlyticsService.instance.log('App started cleanly');
    }

    PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
      debugPrint('Uncaught Platform/Isolate error: $error');
      CrashlyticsService.instance.recordError(
        error,
        stack,
        reason: 'Uncaught Platform/Isolate Error',
        fatal: true,
      );
      return true;
    };

    try {
      await AdsService.init();
      await AdsFreeManager.instance.load();
      InterstitialAdManager.instance.preload();
      RewardedAdManager.instance.preload();
      AppOpenAdManager.instance.preload();
    } catch (e, stack) {
      debugPrint('Ads initialization error: $e');
      await CrashlyticsService.instance.recordError(
        e,
        stack,
        reason: 'AdsService init error',
      );
    }

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.white,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
    );

    runApp(const RihlaApp());
  }, (Object error, StackTrace stack) {
    debugPrint('Uncaught Zone Error: $error');
    CrashlyticsService.instance.recordError(
      error,
      stack,
      reason: 'Uncaught Zone Error in main()',
      fatal: true,
    );
  });
}

class RihlaApp extends StatefulWidget {
  const RihlaApp({super.key});

  @override
  State<RihlaApp> createState() => _RihlaAppState();
}

class _RihlaAppState extends State<RihlaApp> {
  final AppOpenAdLifecycleObserver _adsLifecycleObserver =
      AppOpenAdLifecycleObserver();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(_adsLifecycleObserver);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(_adsLifecycleObserver);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'رحلة - Rihla',
      navigatorObservers: [AdsRouteObserver()],
      // Force Arabic RTL default directionality throughout the entire application
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        );
      },
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF8F6F0),
        primaryColor: const Color(0xFF1C5340),
        fontFamily: GoogleFonts.amiri().fontFamily,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1C5340),
          primary: const Color(0xFF1C5340),
          secondary: const Color(0xFFC8974A),
          surface: Colors.white,
        ),
      ),
      home: const SplashScreen(),
    );
  }
}

/// Custom Fallback Screen in Arabic when a rendering error occurs.
class CustomErrorApp extends StatelessWidget {
  final FlutterErrorDetails errorDetails;

  const CustomErrorApp({super.key, required this.errorDetails});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: Colors.white,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      color: Colors.redAccent,
                      size: 64,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'حدث خطأ غير متوقع',
                      style: GoogleFonts.amiri(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'تم تسجيل المشكلة وسيتم معالجتها فوراً. نعتذر عن هذا الخلل.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.lato(fontSize: 14, color: Colors.grey),
                    ),
                    if (kDebugMode) ...[
                      const SizedBox(height: 16),
                      SingleChildScrollView(
                        child: Text(
                          errorDetails.exceptionAsString(),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.red,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
