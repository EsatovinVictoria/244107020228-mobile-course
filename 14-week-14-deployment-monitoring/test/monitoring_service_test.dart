import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week5_offline_notes/core/monitoring_service.dart';
import 'package:week5_offline_notes/data/prefs.dart';
import 'package:week5_offline_notes/pages/settings_page.dart';

class FakeMonitoringReporter implements MonitoringReporter {
  final List<String> loggedEvents = [];
  final List<Map<String, Object>> loggedParameters = [];
  final List<Object> recordedErrors = [];

  @override
  bool get isInitialized => true;

  @override
  Future<bool> initialize() async => true;

  @override
  Future<void> logEvent(
    String name, {
    Map<String, Object> parameters = const {},
  }) async {
    loggedEvents.add(name);
    loggedParameters.add(MonitoringService.sanitizeParameters(parameters));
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
    recordedErrors.add(error);
  }
}

class FakePrefsRepository extends PrefsRepository {
  bool _darkMode = false;

  @override
  Future<bool> getDarkMode() async => _darkMode;

  @override
  Future<void> setDarkMode(bool value) async {
    _darkMode = value;
  }

  @override
  Future<String?> getLastOpened() async => '2026-11-30T18:55:00';
}

void main() {
  group('MonitoringService Privacy & Telemetry Tests', () {
    test('sanitizeParameters menghapus seluruh kunci sensitif dan PII', () {
      final raw = <String, Object>{
        'screen_name': 'settings',
        'email': 'user@example.com',
        'token': 'secret-jwt-token',
        'password': 'password123',
        'api_key': 'AIzaSyFakeKey',
        'body': 'Isi catatan pribadi',
        'nik': '1234567890123456',
      };

      final clean = MonitoringService.sanitizeParameters(raw);

      expect(clean.keys, ['screen_name']);
      expect(clean['screen_name'], 'settings');
      expect(clean.containsKey('email'), isFalse);
      expect(clean.containsKey('token'), isFalse);
      expect(clean.containsKey('password'), isFalse);
      expect(clean.containsKey('api_key'), isFalse);
      expect(clean.containsKey('body'), isFalse);
      expect(clean.containsKey('nik'), isFalse);
    });

    test('MonitoringService tetap aman tanpa crash saat Firebase belum terinisialisasi', () async {
      final service = MonitoringService.instance;
      await service.logBetaFeedbackSent('home');
      await service.recordNonFatalError(
        StateError('Test non-fatal'),
        StackTrace.current,
        reason: 'Unit test fallback',
      );
      expect(service.isInitialized, isFalse);
    });
  });

  group('SettingsPage Telemetry Widget Tests', () {
    testWidgets(
      'menekan tombol uji mengirim event beta_feedback_sent dan laporan non-fatal',
      (tester) async {
        final fakeMonitoring = FakeMonitoringReporter();
        final fakePrefs = FakePrefsRepository();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              monitoringServiceProvider.overrideWithValue(fakeMonitoring),
              prefsRepositoryProvider.overrideWithValue(fakePrefs),
            ],
            child: const MaterialApp(home: SettingsPage()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Beta Telemetry & Monitoring'), findsOneWidget);

        await tester.tap(find.byKey(const Key('send_analytics_event_button')));
        await tester.pumpAndSettle();

        expect(fakeMonitoring.loggedEvents, ['beta_feedback_sent']);
        expect(fakeMonitoring.loggedParameters.first, {
          'screen_name': 'settings',
        });
        expect(
          find.text('Event Analytics beta_feedback_sent telah dikirim.'),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const Key('send_crashlytics_nonfatal_button')),
        );
        await tester.pumpAndSettle();

        expect(fakeMonitoring.recordedErrors, hasLength(1));
        expect(
          find.text('Laporan non-fatal Crashlytics telah dikirim.'),
          findsOneWidget,
        );
      },
    );
  });
}
