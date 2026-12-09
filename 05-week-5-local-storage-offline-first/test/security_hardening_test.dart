import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';
import 'package:week5_offline_notes/data/api_client.dart';
import 'package:week5_offline_notes/core/monitoring_service.dart';

void main() {
  group('Hardening konfigurasi Android', () {
    late String manifest;
    late String networkConfig;

    setUpAll(() {
      manifest = File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync();
      networkConfig = File(
        'android/app/src/main/res/xml/network_security_config.xml',
      ).readAsStringSync();
    });

    test('backup dinonaktifkan agar data lokal tidak ikut tercadangkan', () {
      expect(manifest, contains('android:allowBackup="false"'));
    });

    test('cleartext traffic ditolak pada manifest dan network config', () {
      expect(manifest, contains('android:usesCleartextTraffic="false"'));
      expect(
        manifest,
        contains(
          'android:networkSecurityConfig="@xml/network_security_config"',
        ),
      );
      expect(networkConfig, contains('cleartextTrafficPermitted="false"'));
      expect(
        networkConfig,
        isNot(contains('cleartextTrafficPermitted="true"')),
      );
    });

    test('network config hanya mempercayai CA sistem, bukan CA pengguna', () {
      expect(networkConfig, contains('src="system"'));
      expect(networkConfig, isNot(contains('src="user"')));
    });

    test('aplikasi tidak menandai debuggable pada manifest utama', () {
      expect(manifest, isNot(contains('android:debuggable="true"')));
    });
  });

  group('Redaksi log jaringan', () {
    test('LogInterceptor tidak terpasang saat logging dimatikan (release)', () {
      final dio = createDio(enableLogging: false);

      expect(dio.interceptors.whereType<LogInterceptor>(), isEmpty);
    });

    test(
      'LogInterceptor debug tidak mencatat body request maupun response',
      () {
        final dio = createDio(enableLogging: true);
        final interceptor = dio.interceptors.whereType<LogInterceptor>().single;

        expect(interceptor.requestBody, isFalse);
        expect(interceptor.responseBody, isFalse);
      },
    );

    test('base URL API memakai HTTPS', () {
      final dio = createDio(enableLogging: false);

      expect(dio.options.baseUrl, startsWith('https://'));
    });
  });

  group('Minimisasi data telemetry', () {
    test('parameter sensitif tidak lolos ke layanan monitoring', () {
      final clean = MonitoringService.sanitizeParameters({
        'screen_name': 'home',
        'token': 'abc',
        'email': 'a@b.c',
        'api_key': 'k',
      });

      expect(clean, {'screen_name': 'home'});
    });
  });
}
