# 14-week-14-deployment-monitoring

## Tujuan Pembelajaran

Setelah menyelesaikan codelab ini, mahasiswa diharapkan mampu:
1. Menjelaskan alur kandidat rilis dari pipeline CI hingga pengujian beta terbatas.
2. Menyiapkan versi aplikasi, build number, dan Android App Bundle (AAB) untuk pengujian internal.
3. Mengonfigurasi Firebase Crashlytics dan Firebase Analytics secara aman tanpa membocorkan data pribadi.
4. Meninjau sinyal rilis, melakukan triage, serta menentukan keputusan melanjutkan atau menahan rilis berdasarkan bukti.
5. Menggunakan AI secara bertanggung jawab saat menganalisis log yang sudah disamarkan.

---

## Alur Rilis Beta dan Monitoring

1. Pastikan commit kandidat rilis lulus seluruh pemeriksaan otomatis (dart format, flutter analyze --fatal-infos, flutter test).
2. Naikkan versi dan build number pada pubspec.yaml (dari 1.1.0+2 menjadi 1.2.0+3) lalu bangun Android App Bundle (AAB) rilis.
3. Distribusikan build kandidat melalui Google Play Internal Testing atau alternatif privat Firebase App Distribution kepada tester terbatas.
4. Kumpulkan sinyal crash melalui Firebase Crashlytics dan sinyal penggunaan fitur non-sensitif melalui Firebase Analytics.
5. Reproduksi temuan berdasarkan bukti dan stack trace, lalu putuskan untuk melanjutkan atau menahan perluasan distribusi.

---

## Implementasi Kandidat Rilis dan Telemetry

### 1. Kandidat Rilis (pubspec.yaml)

Versi aplikasi pada 05-week-5-local-storage-offline-first/pubspec.yaml dinaikkan menjadi 1.2.0+3 (versi aplikasi 1.2.0, build number 3) dengan penambahan dependensi firebase_core, firebase_crashlytics, dan firebase_analytics.

### 2. Konfigurasi Crashlytics dan Analytics (lib/core/monitoring_service.dart)

Penanganan error global didaftarkan setelah Firebase.initializeApp() berhasil dijalankan:

```dart
FlutterError.onError =
    FirebaseCrashlytics.instance.recordFlutterFatalError;
PlatformDispatcher.instance.onError = (error, stack) {
  FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
  return true;
};
```

Event Analytics non-sensitif dicatat melalui metode terpusat dengan sanitasi parameter:

```dart
await FirebaseAnalytics.instance.logEvent(
  name: 'beta_feedback_sent',
  parameters: {'screen_name': screenName},
);
```

Parameter sensitif (email, token, password, secret, api_key, nik, phone, body, content, user_id) diblokir secara otomatis oleh MonitoringService.sanitizeParameters sebelum data dikirim ke layanan monitoring.

### 3. Layar Pengaturan dan Uji Telemetry (lib/pages/settings_page.dart)

Halaman Pengaturan (dapat diakses melalui ikon pengaturan di AppBar halaman utama) menyediakan dua tombol uji khusus beta:
- Kirim Event Analytics Uji: memicu event beta_feedback_sent dengan parameter screen_name bernilai settings.
- Kirim Non-Fatal Error Uji: mengirim laporan StateError non-fatal ke Crashlytics dengan alasan Verifikasi Crashlytics beta 1.2.0+3.

---

## Hasil Pemeriksaan Lokal Sebelum Rilis

Pemeriksaan dijalankan pada direktori 05-week-5-local-storage-offline-first:

### 1. Formatter (dart format)

```text
dart format --output=none --set-exit-if-changed lib test integration_test
Formatted 36 files (0 changed).
```

### 2. Static Analysis Ketat (dart analyze --fatal-infos)

```text
Analyzing 05-week-5-local-storage-offline-first...
No issues found!
```

### 3. Automated Unit dan Widget Tests (flutter test)

```text
00:15 +58: All tests passed!
```

Pengujian mencakup 3 test baru pada test/monitoring_service_test.dart yang memverifikasi pemblokiran parameter sensitif (PII), fallback aman saat Firebase belum terinisialisasi, serta interaksi tombol uji telemetry pada SettingsPage.

---

## Bukti Distribusi Beta dan Monitoring Firebase

Laporan lengkap kandidat rilis, skenario distribusi, keputusan rilis, dan prosedur sanitasi log AI didokumentasikan pada docs/release-report.md.

Ringkasan hasil pengujian nyata pada Firebase Console (3 Desember 2026):
- Jalur distribusi privat: Firebase App Distribution untuk rilis 1.2.0 (3) (app-release.apk dan app-release.aab 52.7 MB dibangun lokal dengan google-services.json aktif).
- Metrik Crashlytics rilis 1.2.0 (3): 2 active users, Crash-free users 100%, Crash-free sessions 100%, 0 fatal crash, 0 ANR.
- Verifikasi non-fatal Crashlytics: 1 laporan non-fatal berhasil terekam pada package:week5_offline_notes/pages/settings_page.dart:103 dengan pesan Bad state: Non-fatal beta verification error pada versi 1.2.0.
- Event Analytics beta_feedback_sent telah dipicu dari perangkat uji dengan parameter non-sensitif screen_name (menunggu agregasi rekap harian Analytics).

### 1. Unggah Rilis Beta 1.2.0 (3) di Firebase App Distribution (uploadFirebase.png)

![Unggah Rilis Beta di Firebase App Distribution](screenshots/uploadFirebase.png)

### 2. Pengisian Catatan Rilis Beta (releaseNotes.png)

![Catatan Rilis Beta 1.2.0+3](screenshots/releaseNotes.png)

### 3. Status Distribusi dan Automated Test Results (firebaseDistribution.png)

![Detail Distribusi Firebase App Distribution](screenshots/firebaseDistribution.png)

### 4. Dashboard Crashlytics: 100% Crash-Free Users pada Rilis 1.2.0 (3) (crahslytics.png)

![Dashboard Crashlytics 100% Crash-Free](screenshots/crahslytics.png)

### 5. Verifikasi Laporan Non-Fatal Error di Crashlytics (crashlytics2.png)

![Verifikasi Non-Fatal Error di Crashlytics](screenshots/crashlytics2.png)

---

## Tugas

- [x] Menyiapkan kandidat beta versi 1.2.0+3 beserta hasil pemeriksaan dart format, dart analyze --fatal-infos, dan flutter test (58/58 lulus).
- [x] Mengonfigurasi Firebase Crashlytics (FlutterError.onError dan PlatformDispatcher.instance.onError) serta event Analytics non-sensitif (beta_feedback_sent) dengan sanitasi parameter PII.
- [x] Menyusun docs/release-report.md berisi status distribusi, hasil uji, temuan, dampak, keputusan rilis, langkah berikutnya, dan dokumentasi sanitasi log AI.
- [x] Mendokumentasikan alternatif distribusi privat (Firebase App Distribution) dan keterbatasan akses Play Console secara jujur tanpa membuat bukti tiruan.

---

## Refleksi

### 1. Bukti apa yang diperlukan sebelum memperluas distribusi beta?

Jawaban: Sebelum memperluas distribusi beta ke audiens yang lebih besar, diperlukan bukti objektif meliputi: hasil pipeline CI hijau (format, analyze --fatal-infos, dan seluruh unit/widget test lulus pada commit kandidat), bukti instalasi dan pengujian alur utama pada perangkat Android nyata oleh tester internal, tingkat crash-free users/sessions yang tinggi pada dashboard Crashlytics tanpa crash fatal pada alur inti, serta verifikasi bahwa event Analytics non-sensitif tercatat dengan versi dan build number yang tepat tanpa kebocoran data pribadi.

### 2. Bagaimana Anda memutuskan untuk menahan atau melanjutkan rilis?

Jawaban: Keputusan diambil berdasarkan dampak dan risiko terhadap alur utama pengguna. Rilis ditahan (hold atau rollback track) apabila ditemukan crash fatal berulang pada fitur inti (seperti gagal membuka daftar catatan atau kehilangan data lokal), regresi keamanan/privasi, atau laporan reproduktif dari tester yang menghambat penggunaan dasar. Rilis baru dilanjutkan setelah akar masalah direproduksi, diperbaiki dengan regression test, nomor build dinaikkan, dan build baru diverifikasi kembali pada perangkat uji.

### 3. Data apa yang tidak perlu dikirim ke layanan monitoring?

Jawaban: Data yang tidak boleh dan tidak perlu dikirim ke Crashlytics, Analytics, maupun layanan AI meliputi informasi pengenal pribadi (PII) seperti nama lengkap, alamat email, nomor telepon, dan NIK; kredensial serta rahasia seperti password, token autentikasi, API key, dan isi keystore; serta konten privat milik pengguna seperti isi catatan lokal, teks hasil OCR dokumen sensitif, atau payload formulir mentah.

---

## Referensi

- Slide Minggu 14: Deployment dan Monitoring (Indonesia): https://jti-polinema.github.io/flutter-codelab/00-slides/Week_14_Deployment_Monitoring.html
- Flutter: Build and release an Android app: https://docs.flutter.dev/deployment/android
- Google Play: Internal testing: https://support.google.com/googleplay/android-developer/answer/9845334
- Firebase Crashlytics for Flutter: https://firebase.google.com/docs/crashlytics/flutter/get-started
- Firebase Analytics for Flutter: https://firebase.google.com/docs/analytics/get-started?platform=flutter
- Firebase App Distribution: https://firebase.google.com/docs/app-distribution
