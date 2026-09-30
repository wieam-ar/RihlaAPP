import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Centralized, production-ready service for Firebase Crashlytics.
/// Handles platform guarding (no-op on Web), proper initialization ordering,
/// and safe fallbacks when Firebase is uninitialized.
class CrashlyticsService {
  CrashlyticsService._();

  static final CrashlyticsService instance = CrashlyticsService._();

  bool _isInitialized = false;

  /// Returns true if Crashlytics is supported on the current platform and successfully initialized.
  bool get isSupported => !kIsWeb && _isInitialized;

  /// Initializes Firebase Crashlytics collection and attaches Flutter framework error handlers.
  /// MUST be called ONLY AFTER `Firebase.initializeApp()` has successfully completed.
  Future<void> init() async {
    if (kIsWeb) {
      debugPrint('[CrashlyticsService] Skipped initialization (Crashlytics is not supported on Web).');
      return;
    }

    if (_isInitialized) return;

    try {
      // 1. Pass uncaught Flutter framework errors to Crashlytics
      FlutterError.onError = (FlutterErrorDetails details) {
        FlutterError.presentError(details);
        if (_isInitialized) {
          FirebaseCrashlytics.instance.recordFlutterFatalError(details);
        }
      };

      // 2. Enable Crashlytics data collection
      await FirebaseCrashlytics.instance
          .setCrashlyticsCollectionEnabled(!kDebugMode || kReleaseMode);

      _isInitialized = true;
      debugPrint('[CrashlyticsService] Initialized successfully.');
    } catch (e, stack) {
      _isInitialized = false;
      debugPrint('[CrashlyticsService] Failed to initialize Crashlytics: $e\n$stack');
    }
  }

  /// Records a non-fatal or fatal error with optional stacktrace and reason.
  Future<void> recordError(
    dynamic exception,
    StackTrace? stack, {
    String? reason,
    bool fatal = false,
  }) async {
    debugPrint('[CrashlyticsService] Record error: $exception (reason: $reason)');
    if (!isSupported) return;

    try {
      await FirebaseCrashlytics.instance.recordError(
        exception,
        stack,
        reason: reason,
        fatal: fatal,
      );
    } catch (e) {
      debugPrint('[CrashlyticsService] recordError failed: $e');
    }
  }

  /// Adds a custom log message to the next crash report.
  Future<void> log(String message) async {
    debugPrint('[CrashlyticsService] Log: $message');
    if (!isSupported) return;

    try {
      await FirebaseCrashlytics.instance.log(message);
    } catch (e) {
      debugPrint('[CrashlyticsService] log failed: $e');
    }
  }

  /// Sets user ID for crash reports to easily identify affected users.
  Future<void> setUserIdentifier(String userId) async {
    if (!isSupported) return;

    try {
      await FirebaseCrashlytics.instance.setUserIdentifier(userId);
    } catch (e) {
      debugPrint('[CrashlyticsService] setUserIdentifier failed: $e');
    }
  }

  /// Sets a key-value attribute for crash context.
  Future<void> setCustomKey(String key, Object value) async {
    if (!isSupported) return;

    try {
      await FirebaseCrashlytics.instance.setCustomKey(key, value);
    } catch (e) {
      debugPrint('[CrashlyticsService] setCustomKey failed: $e');
    }
  }

  /// Forces a test crash to verify Crashlytics in release mode.
  void testCrash() {
    if (!isSupported) {
      debugPrint('[CrashlyticsService] Cannot trigger test crash: Crashlytics is not supported or not initialized.');
      return;
    }
    log('Testing Firebase Crashlytics crash via testCrash()');
    FirebaseCrashlytics.instance.crash();
  }
}
