# Laporan Rilis Beta, Distribusi, dan Monitoring (Minggu 14)

## 1. Informasi Kandidat Rilis

- Nama Aplikasi: Offline Notes (05-week-5-local-storage-offline-first)
- Application ID Android: com.example.week5_offline_notes
- Versi / Build Number: 1.2.0+3 (naik dari 1.1.0+2 pada Minggu 13)
- Branch Kandidat: feature/week14-deployment-monitoring
- Artefak Build: app-release.aab dan app-release.apk (dibangun otomatis oleh GitHub Actions workflow Flutter CI ke artefak android-builds)
- Hasil Pemeriksaan Sebelum Rilis:
  - dart format: 100% terformat rapi (0 perubahan tertunda)
  - dart analyze --fatal-infos: No issues found (0 error, 0 warning, 0 info)
  - flutter test: 58/58 unit & widget tests lulus (termasuk pengujian sanitasi parameter Analytics & Crashlytics fallback)

---

## 2. Konfigurasi Telemetry (Firebase Crashlytics & Analytics)

Implementasi berada pada lib/core/monitoring_service.dart dan terhubung pada lib/main.dart serta lib/pages/settings_page.dart:
1. Crashlytics Error Hooks:
   - FlutterError.onError diarahkan ke FirebaseCrashlytics.instance.recordFlutterFatalError.
   - PlatformDispatcher.instance.onError diarahkan ke FirebaseCrashlytics.instance.recordError(..., fatal: true).
   - Tombol uji non-fatal di halaman Pengaturan mengirim StateError dengan fatal: false dan alasan Verifikasi Crashlytics beta 1.2.0+3.
2. Event Analytics Non-Sensitif:
   - Nama event: beta_feedback_sent
   - Parameter: screen_name (contoh: settings)
   - Sanitasi otomatis: MonitoringService.sanitizeParameters memblokir seluruh kunci sensitif (email, token, password, secret, api_key, nik, phone, body, content, user_id) sebelum data dikirim ke Firebase Analytics.

---

## 3. Distribusi Beta dan Hasil Verifikasi Perangkat

- Jalur Distribusi Pilihan: Firebase App Distribution (alternatif privat resmi ketika akun Google Play Console berbayar belum tersedia).
- Bukti Distribusi Nyata (3 Desember 2026, 10:46:34 UTC+7):
  - Artefak app-release.apk versi 1.2.0 (3) berhasil diunggah ke Firebase App Distribution (screenshots/uploadFirebase.png).
  - Catatan rilis Beta 1.2.0+3 - Verifikasi Crashlytics & Analytics. berhasil disimpan (screenshots/releaseNotes.png).
  - Automated test results pada Medium Phone, API 30 berjalan pada track rilis 1.2.0 (3) (screenshots/firebaseDistribution.png).
- Hasil Verifikasi Telemetry pada Perangkat Android:
  - Firebase Crashlytics (screenshots/crahslytics.png dan screenshots/crashlytics2.png):
    - Versi terdeteksi: Latest release 1.2.0 (3) dengan 2 active users.
    - Crash-free users: 100% dan Crash-free sessions: 100% (0 fatal crash, 0 ANR).
    - Non-fatal issue terverifikasi masuk: Non-fatal | SettingsPage | package:week5_offline_notes/pages/settings_page.dart:103 dengan pesan Bad state: Non-fatal beta verification error (1 event, 1 user, versi 1.2.0).
  - Firebase Analytics: Event beta_feedback_sent telah dipicu dari tombol uji pada SettingsPage dengan parameter screen_name non-sensitif (menunggu agregasi rekap harian pada tab Analytics Events).
- Catatan Keterbatasan Akses Layanan:
  - Akun Google Play Console berbayar tidak digunakan; distribusi beta dilakukan melalui Firebase App Distribution.
  - File google-services.json dikecualikan dari Git melalui .gitignore demi keamanan konfigurasi.

---

## 4. Temuan, Dampak, Keputusan Rilis, dan Langkah Berikutnya

### Temuan & Dampak
- Temuan 1 (Konfigurasi Gradle di CI): Menerapkan plugin com.google.gms.google-services tanpa berkas google-services.json menyebabkan build CI gagal. Dampak: pipeline CI/CD terblokir. Solusi: aktivasi plugin kondisional di android/app/build.gradle.kts ketika google-services.json tersedia.
- Temuan 2 (Stabilitas Unit Test tanpa Firebase): Pemanggilan FirebaseAnalytics / FirebaseCrashlytics tanpa inisialisasi Firebase memicu exception pada test suite. Dampak: test gagal di lingkungan non-perangkat. Solusi: lapisan abstraksi MonitoringReporter dan pengecekan status isInitialized.
- Temuan 3 (Filter Default Crashlytics): Dashboard Crashlytics secara default hanya memfilter Event type = Crashes (fatal) sehingga laporan non-fatal tidak langsung terlihat sebelum filter diubah ke semua event atau Non-fatals.

### Keputusan Rilis
- Keputusan: Lanjutkan tahap pengujian internal (Proceed with limited beta) dengan pemantauan lanjutan pada tab Analytics Events; belum diperluas ke produksi publik hingga konfigurasi release signing keystore produksi diterapkan dan masa pemantauan 24 jam tetap 100% crash-free.

### Langkah Berikutnya
1. Memantau agregasi event beta_feedback_sent pada Firebase Analytics selama 24 jam ke depan.
2. Menyiapkan keystore produksi yang disimpan aman di GitHub Actions Secrets untuk menggantikan debug signing sebelum distribusi Google Play.
3. Melakukan pembaruan nomor build (1.2.1+4) apabila terdapat perbaikan dari umpan balik tester.

---

## 5. Penggunaan AI dan Sanitasi Log

Saat menggunakan AI untuk membantu analisis log atau troubleshooting build/crash:
1. Konteks log yang disamarkan (redacted): Sebelum diberikan ke AI, seluruh token autentikasi, email pengguna, user ID, path lokal privat, dan API key dihapus/diganti dengan placeholder (misalnya <REDACTED_TOKEN>, <REDACTED_EMAIL>).
2. Contoh konteks log aman yang dianalisis: stack trace tipe exception (StateError / MissingPluginException), nama berkas dan nomor baris kode (lib/core/monitoring_service.dart), serta versi Flutter/Gradle.
3. Cara verifikasi saran AI: Setiap saran perbaikan diverifikasi ulang menggunakan kode sumber lokal, dart analyze --fatal-infos, flutter test (58/58 lulus), dan pengujian langsung pada perangkat uji.
