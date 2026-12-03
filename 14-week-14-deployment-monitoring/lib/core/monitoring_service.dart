import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

abstract interface class MonitoringReporter {
  bool get isInitialized;
  Future<bool> initialize();
  Future<void> logEvent(
    String name, {
    Map<String, Object> parameters = const {},
  });
  Future<void> logBetaFeedbackSent(String screenName);
  Future<void> recordNonFatalError(
    Object error,
    StackTrace stack, {
    String? reason,
  });
}

class MonitoringService implements MonitoringReporter {
  MonitoringService._();

  static final MonitoringService instance = MonitoringService._();

  static const Set<String> _blockedParameterKeys = {
    'email',
    'token',
    'password',
    'secret',
    'api_key',
    'apikey',
    'nik',
    'phone',
    'body',
    'content',
    'user_id',
  };

  bool _isInitialized = false;

  @override
  bool get isInitialized => _isInitialized;

  static Map<String, Object> sanitizeParameters(
    Map<String, Object> parameters,
  ) {
    final sanitized = <String, Object>{};
    for (final entry in parameters.entries) {
      final lowerKey = entry.key.trim().toLowerCase();
      if (_blockedParameterKeys.contains(lowerKey)) {
        continue;
      }
      sanitized[entry.key] = entry.value;
    }
    return sanitized;
  }

  @override
  Future<bool> initialize() async {
    if (_isInitialized) return true;
    try {
      await Firebase.initializeApp();
      FlutterError.onError =
          FirebaseCrashlytics.instance.recordFlutterFatalError;
      PlatformDispatcher.instance.onError = (error, stack) {
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
        return true;
      };
      _isInitialized = true;
      return true;
    } catch (_) {
      _isInitialized = false;
      return false;
    }
  }

  @override
  Future<void> logEvent(
    String name, {
    Map<String, Object> parameters = const {},
  }) async {
    final safeParams = sanitizeParameters(parameters);
    if (!_isInitialized) return;
    await FirebaseAnalytics.instance.logEvent(
      name: name,
      parameters: safeParams.isEmpty ? null : safeParams,
    );
  }

  @override
  Future<void> logBetaFeedbackSent(String screenName) {
    return logEvent(
      'beta_feedback_sent',
      parameters: {'screen_name': screenName},
    );
  }

  @override
  Future<void> recordNonFatalError(
    Object error,
    StackTrace stack, {
    String? reason,
  }) async {
    if (!_isInitialized) return;
    await FirebaseCrashlytics.instance.recordError(
      error,
      stack,
      reason: reason,
      fatal: false,
    );
  }
}
