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

## 3. Distribusi Beta dan Status Verifikasi Perangkat

- Jalur Distribusi Pilihan: Firebase App Distribution (alternatif privat resmi ketika akun Google Play Console berbayar belum tersedia).
- Status Saat Ini: Menunggu penambahan google-services.json dari Firebase Console milik pengguna dan pengunggahan artefak AAB/APK beta 1.2.0+3 ke Firebase App Distribution serta pengujian langsung pada perangkat Android.
- Catatan Keterbatasan Akses Layanan:
  - Akun Google Play Console berbayar tidak digunakan; distribusi beta terbatas diarahkan melalui Firebase App Distribution.
  - File google-services.json tidak disimpan di repositori Git demi keamanan konfigurasi, dan plugin Gradle Google Services / Crashlytics dikonfigurasi aktif otomatis ketika google-services.json tersedia secara lokal.
  - Tidak ada bukti dashboard Firebase atau hasil instalasi perangkat yang dibuat-buat; tangkapan layar nyata akan ditambahkan setelah pengujian perangkat selesai dilakukan.

---

## 4. Temuan, Dampak, Keputusan Rilis, dan Langkah Berikutnya

### Temuan & Dampak
- Temuan 1 (Konfigurasi Gradle di CI): Menerapkan plugin com.google.gms.google-services tanpa berkas google-services.json menyebabkan build CI gagal. Dampak: pipeline CI/CD terblokir. Solusi: aktivasi plugin kondisional di android/app/build.gradle.kts ketika google-services.json tersedia.
- Temuan 2 (Stabilitas Unit Test tanpa Firebase): Pemanggilan FirebaseAnalytics / FirebaseCrashlytics tanpa inisialisasi Firebase memicu exception pada test suite. Dampak: test gagal di lingkungan non-perangkat. Solusi: lapisan abstraksi MonitoringReporter dan pengecekan status isInitialized.

### Keputusan Rilis
- Keputusan Sementara: Tahan perluasan rilis (Hold broader rollout) sampai verifikasi instalasi beta pada perangkat Android, konfirmasi event beta_feedback_sent di Analytics, dan verifikasi laporan non-fatal di dashboard Crashlytics selesai dibuktikan dengan tangkapan layar nyata.

### Langkah Berikutnya
1. Unduh google-services.json dari Firebase Console dan letakkan pada 05-week-5-local-storage-offline-first/android/app/google-services.json.
2. Bangun AAB/APK beta 1.2.0+3 dan unggah ke Firebase App Distribution untuk tester internal.
3. Jalankan uji event Analytics & non-fatal Crashlytics di perangkat Android melalui menu Pengaturan.
4. Dokumentasikan bukti screenshot nyata ke 14-week-14-deployment-monitoring/screenshots/ dan perbarui status keputusan rilis.

---

## 5. Penggunaan AI dan Sanitasi Log

Saat menggunakan AI untuk membantu analisis log atau troubleshooting build/crash:
1. Konteks log yang disamarkan (redacted): Sebelum diberikan ke AI, seluruh token autentikasi, email pengguna, user ID, path lokal privat, dan API key dihapus/diganti dengan placeholder (misalnya <REDACTED_TOKEN>, <REDACTED_EMAIL>).
2. Contoh konteks log aman yang dianalisis: stack trace tipe exception (StateError / MissingPluginException), nama berkas dan nomor baris kode (lib/core/monitoring_service.dart), serta versi Flutter/Gradle.
3. Cara verifikasi saran AI: Setiap saran perbaikan diverifikasi ulang menggunakan kode sumber lokal, dart analyze --fatal-infos, flutter test (58/58 lulus), dan pengujian langsung pada perangkat uji.
