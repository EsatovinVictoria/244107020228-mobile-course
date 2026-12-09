# 15-week-15-secure-mobile-development

## Tujuan dan Ruang Lingkup

Review keamanan dan hardening ini dilakukan pada aplikasi Offline Notes (05-week-5-local-storage-offline-first, versi 1.2.0+3) dengan mengacu pada OWASP Mobile Top 10 (2024). Keamanan diterapkan sebagai properti sistem mulai dari perancangan ancaman, perbaikan kode dan konfigurasi platform, pengujian negatif dan regresi, hingga pencatatan risiko sisa.

Seluruh pengujian hanya dilakukan pada aplikasi, kode sumber, dan artefak build milik sendiri tanpa memakai data pribadi asli maupun kredensial produksi.

---

## Ringkasan Dokumen Keamanan

1. docs/threat-model.md: Pemetaan 8 aset aplikasi (API key Gemini, catatan SQLite, lalu lintas API, log aplikasi, binary APK/AAB, data telemetry, dependensi, serta input media AI), ancaman, kontrol awal, dan prioritas risiko.
2. docs/security-review.md: Inventaris endpoint dan penyimpanan, 4 temuan dan perbaikan nyata (SEC-001 hingga SEC-004), hasil pemeriksaan false positive kata kunci sensitif, serta verifikasi review berbantuan AI.
3. docs/risk-register.md: Daftar 9 risiko beserta kontrol, status (Ditutup, Dikurangi, Diterima, Terbuka), serta justifikasi eksplisit untuk setiap risiko yang diterima dan risiko yang wajib ditutup sebelum rilis publik.

---

## Ringkasan Temuan dan Hardening Nyata

1. SEC-001 (Pemindahan API Key dari Query String ke Header):
   Tiga pemanggilan Gemini API di lib/ai/ai_service.dart (ask, askStream, dan multimodal) sebelumnya menyisipkan API key pada parameter URL ?key=. Kunci dipindahkan ke header x-goog-api-key melalui helper _authHeaders sehingga tidak tercatat di URL maupun log proxy. Diverifikasi dengan test/ai_chat_test.dart.
2. SEC-002 (Hardening AndroidManifest dan Network Security Config):
   Menambahkan android:allowBackup="false", android:usesCleartextTraffic="false", dan android:networkSecurityConfig="@xml/network_security_config" pada android/app/src/main/AndroidManifest.xml, disertai berkas android/app/src/main/res/xml/network_security_config.xml yang menolak cleartext traffic dan hanya mempercayai CA sistem. Diverifikasi dengan test/security_hardening_test.dart.
3. SEC-003 (Redaksi Log Jaringan pada Build Release):
   Memperbarui createDio di lib/data/api_client.dart agar LogInterceptor hanya aktif pada kDebugMode serta mengatur requestBody dan responseBody bernilai false. Diverifikasi dengan test/security_hardening_test.dart.
4. SEC-004 (Obfuscation dan Split Debug Info pada Build Release):
   Menambahkan --obfuscate --split-debug-info=build/symbols pada perintah build APK dan AAB di .github/workflows/flutter-ci.yml serta menyimpan folder build/symbols sebagai artefak CI untuk membaca stack trace produksi.

---

## Hasil Verifikasi Mesin Hijau

Seluruh pemeriksaan dijalankan pada direktori 05-week-5-local-storage-offline-first setelah perubahan terakhir:

### 1. Formatter (dart format)

```text
Formatted 37 files (2 changed) in 0.33 seconds.
```

### 2. Static Analysis Ketat (dart analyze --fatal-infos)

```text
Analyzing lib, test, integration_test...
No issues found!
```

### 3. Automated Unit, Security, dan Widget Tests (flutter test)

```text
00:00 +0: AiService Unit Tests
00:04 +11: ChatScreen Widget Tests
00:07 +49: NotesPage Widget Tests
00:11 +64: App renders Offline Notes title
00:13 +66: All tests passed!
```

Sebanyak 66 dari 66 tests lulus 100%, mencakup test/security_hardening_test.dart (uji negatif penolakan cleartext, penonaktifan backup, CA sistem, redaksi log release, dan sanitasi telemetry) serta test/ai_chat_test.dart (memastikan kunci tidak muncul di URL).

### 4. Build Release dengan Obfuscation

```text
flutter build apk --release --obfuscate --split-debug-info=build/symbols
Built build\app\outputs\flutter-apk\app-release.apk (49.9MB)
```

Simbol debug terpisah berhasil dihasilkan pada build/symbols (app.android-arm.symbols, app.android-arm64.symbols, dan app.android-x64.symbols).

---

## Mini Project / Industry Challenge: Security Review Aplikasi Kampus

Skenario yang dipilih: aplikasi pengumuman dan layanan mahasiswa kampus (Campus Notify) dengan autentikasi JWT, API pengumuman akademik, dan penyimpanan lokal.

### 1. Tiga Aset Paling Kritis dan Ancaman Relevan
1. Access token dan refresh token mahasiswa: terancam pencurian sesi apabila disimpan di SharedPreferences, tertulis ke log, atau terbaca melalui backup perangkat.
2. Data akademik dan identitas mahasiswa (NIM, status registrasi): terancam akses tidak sah (IDOR) apabila server hanya mengandalkan parameter ID tanpa validasi kepemilikan sesi.
3. Endpoint autentikasi dan pengumuman resmi kampus: terancam serangan man-in-the-middle atau downgrade HTTP apabila TLS dan validasi sertifikat tidak ditegakkan.

### 2. Dua Kontrol Wajib dan Dua Risiko yang Secara Sadar Diterima
- Kontrol Wajib 1: Penyimpanan access dan refresh token secara eksklusif di flutter_secure_storage dengan rotasi dan penghapusan penuh saat logout atau error 401/403 berulang, dilengkapi otorisasi ketat di server.
- Kontrol Wajib 2: Penolakan cleartext traffic (usesCleartextTraffic="false" + network_security_config), redaksi log pada build release, serta obfuscation pada artefak rilis.
- Risiko Diterima 1: Cache pengumuman publik kampus disimpan di penyimpanan lokal tanpa enkripsi database penuh, karena bersifat publik/internal dan menghindari kompleksitas migrasi SQLCipher pada sprint ini.
- Risiko Diterima 2: Aplikasi tidak menerapkan deteksi root/jailbreak agresif pada tahap awal agar tidak memblokir pengguna dengan ROM kustom yang sah, sambil tetap mengandalkan otorisasi di server.

### 3. Rencana Verifikasi dalam Satu Sprint
- Hari 1-2: Threat modeling, review statis manifest/dependensi (flutter pub outdated), dan inventaris penyimpanan lokal.
- Hari 3-5: Implementasi TokenStore berbasis flutter_secure_storage, hardening manifest/jaringan, dan redaksi log.
- Hari 6-8: Penulisan unit test dan uji negatif (401/403, logout hapus token, validasi manifest/network config).
- Hari 9-10: Uji build release terobfuskasi, verifikasi adb shell run-as pada build debug sendiri, dan finalisasi risk register.

### 4. Trade-off Keamanan, Kegunaan, dan Jadwal Pengembangan
Menambahkan kontrol maksimal seperti enkripsi SQLite penuh, certificate pinning ketat tanpa infrastruktur rotasi, dan pemblokiran perangkat root akan memperpanjang waktu pengembangan serta berisiko memutus akses pengguna sah saat sertifikat diperbarui. Oleh karena itu, sprint diprioritaskan pada kontrol berimbas tinggi dan minim gesekan (secure storage untuk token, otorisasi server, nonaktif backup, penolakan cleartext, dan redaksi log).

---

## Refleksi

### 1. Risiko keamanan apa yang paling berdampak pada aplikasi Anda dan mengapa?

Jawaban: Risiko paling berdampak adalah kebocoran API key Gemini melalui query string URL (SEC-001) serta distribusi release menggunakan debug signing key (RISK-006). API key yang masuk ke parameter URL berisiko terekam di log proxy atau alat pemantau jaringan sehingga kuota layanan pengguna dapat disalahgunakan, sementara debug signing key tidak dapat digunakan untuk pembaruan aplikasi yang aman di distribusi publik.

### 2. Kontrol mana yang gagal atau belum ada, dan bagaimana Anda memprioritaskan perbaikannya?

Jawaban: Sebelum review, kontrol yang belum ada adalah pemisahan API key dari URL ke header HTTP, penonaktifan allowBackup dan cleartext traffic di AndroidManifest, penonaktifan LogInterceptor pada build release, serta obfuscation pada pipeline CI. Prioritas perbaikan ditentukan dari kombinasi likelihood dan impact: SEC-001 (kredensial pada URL) diperbaiki pertama karena berdampak langsung pada kebocoran kunci, disusul SEC-002 dan SEC-003 (hardening jaringan, backup, dan log), lalu SEC-004 (obfuscation di CI).

### 3. Bagian mana dari hasil AI yang Anda tolak setelah verifikasi, dan apa alasannya?

Jawaban: Dua saran AI ditolak setelah verifikasi manual. Pertama, saran menambahkan certificate pinning pada Dio ditolak karena aplikasi hanya berkomunikasi dengan domain publik pihak ketiga (jsonplaceholder.typicode.com dan generativelanguage.googleapis.com) yang rotasi sertifikatnya berada di luar kendali pengembang, sesuai peringatan modul agar tidak mem-pin domain pihak ketiga. Kedua, saran mengenkripsi seluruh database SQLite dengan SQLCipher ditolak untuk sprint ini karena catatan lokal tidak menyimpan kredensial atau token.

### 4. Risiko sisa apa yang Anda terima, dan dengan justifikasi apa?

Jawaban: Risiko sisa yang diterima antara lain penyimpanan catatan SQLite tanpa enkripsi penuh pada perangkat yang di-root (RISK-002), ketiadaan certificate pinning pada domain publik (RISK-003), serta pengiriman teks/media ke AI setelah pengguna mengonfirmasi dialog peringatan privasi (RISK-008). Justifikasinya adalah data berklasifikasi terbatas (API key) sudah dilindungi di flutter_secure_storage, backup aplikasi telah dimatikan, komunikasi wajib memakai HTTPS dengan CA sistem, dan penambahan kompleksitas seperti SQLCipher atau pinning domain pihak ketiga justru menimbulkan risiko operasional yang lebih besar daripada manfaatnya saat ini.

---

## Referensi

- Slide Minggu 15: Secure Mobile Development (Indonesia): https://jti-polinema.github.io/flutter-codelab/00-slides/Week_15_Secure_Mobile_Development.html
- OWASP Mobile Top 10: https://owasp.org/www-project-mobile-top-10/
- OWASP Mobile Application Security Verification Standard (MASVS): https://mas.owasp.org/MASVS/
- OWASP Mobile Application Security Testing Guide (MASTG): https://mas.owasp.org/MASTG/
- Flutter: Security: https://docs.flutter.dev/security
- flutter_secure_storage: https://pub.dev/packages/flutter_secure_storage
- Android: Network security configuration: https://developer.android.com/privacy-and-security/security-config
- UU No. 27 Tahun 2022 tentang Pelindungan Data Pribadi: https://peraturan.bpk.go.id/Details/229798/uu-no-27-tahun-2022
- MobSF: Mobile Security Framework: https://github.com/MobSF/Mobile-Security-Framework-MobSF
