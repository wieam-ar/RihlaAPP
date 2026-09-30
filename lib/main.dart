import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';

import 'core/services/crashlytics_service.dart';
import 'data/servives/ads_service.dart';
import 'features/splash/splashScreen.dart';
import 'firebase_options.dart';

void main() {
  runZonedGuarded<Future<void>>(() async {
    // 1. Ensure Flutter binding is initialized before calling native channels
    WidgetsFlutterBinding.ensureInitialized();

    // 2. Custom global error widget (prevents default white/grey screen in release mode)
    ErrorWidget.builder = (FlutterErrorDetails details) {
      return CustomErrorApp(errorDetails: details);
    };

    // 3. STEP 1: Initialize Firebase Core first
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

    // 4. STEP 2: Initialize Crashlytics ONLY AFTER Firebase Core successfully initializes
    if (isFirebaseInitialized) {
      await CrashlyticsService.instance.init();
      await CrashlyticsService.instance.log('App started cleanly');
    }

    // 5. STEP 3: Setup Platform & Isolate uncaught error handler
    PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
      debugPrint('Uncaught Platform/Isolate error: $error');
      CrashlyticsService.instance.recordError(
        error,
        stack,
        reason: 'Uncaught Platform/Isolate Error',
        fatal: true,
      );
      return true; // Marked as handled
    };

    // 6. Initialize optional services (AdMob Ads) safely
    try {
      await AdsService.init();
      InterstitialAdManager.instance.preload();
    } catch (e, stack) {
      debugPrint('Ads initialization error: $e');
      await CrashlyticsService.instance.recordError(
        e,
        stack,
        reason: 'AdsService init error',
      );
    }

    // 7. Configure System UI Overlay (Status & Nav bars)
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.white,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
    );

    // 8. Launch Flutter UI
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

class RihlaApp extends StatelessWidget {
  const RihlaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Rihla',
      theme: ThemeData(
        scaffoldBackgroundColor: const Color.fromARGB(255, 255, 255, 255),
      ),
      home: const SplashScreen(),
    );
  }
}

/// Custom Fallback Screen replacing the blank white screen when a rendering error occurs.
class CustomErrorApp extends StatelessWidget {
  final FlutterErrorDetails errorDetails;

  const CustomErrorApp({super.key, required this.errorDetails});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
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
                  const Text(
                    'Something Went Wrong',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'An unexpected error occurred. Our team has been notified.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: Colors.grey),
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
    );
  }
}
