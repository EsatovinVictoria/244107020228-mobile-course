# Threat Model Aplikasi Offline Notes (Minggu 15)

## 1. Ruang Lingkup

Aplikasi yang ditinjau adalah Offline Notes (05-week-5-local-storage-offline-first, versi 1.2.0+3): catatan lokal SQLite, daftar posts dari REST API publik, fitur AI (chat, OCR, vision, speech-to-text) berbasis Google Gemini API, serta telemetry Firebase Crashlytics dan Analytics. Pengujian hanya dilakukan pada aplikasi dan perangkat milik sendiri, tanpa data pribadi asli dan tanpa kredensial produksi.

## 2. Empat Pertanyaan Threat Modeling

1. Apa yang dilindungi: API key Gemini milik pengguna, isi catatan lokal, gambar dan audio yang dikirim ke fitur AI, data telemetry, serta integritas binary aplikasi.
2. Siapa yang berpotensi menyalahgunakan: pengguna jahat dengan akses fisik ke perangkat, penyerang pada jaringan publik (man-in-the-middle), pihak yang membongkar APK, dan pihak ketiga pada rantai pasok dependensi.
3. Bagaimana jalur serangannya: penyimpanan lokal dan backup, jaringan (URL, header, log), log debug, build release yang dapat dibongkar, serta dependensi pihak ketiga.
4. Kontrol yang tersedia: flutter_secure_storage (Keystore Android), HTTPS, sanitasi parameter telemetry, deteksi NIK dan nomor telepon sebelum dikirim ke AI, serta hardening yang diterapkan minggu ini.

## 3. Aset, Ancaman, Kontrol, dan Risiko Awal

| ID | Aset | Ancaman Relevan | Kontrol Sebelum Review | Kategori OWASP | Risiko Awal |
| :--- | :--- | :--- | :--- | :--- | :--- |
| A1 | API key Gemini | Terbaca dari URL, log proxy, atau riwayat jaringan karena dikirim sebagai query string | Disimpan di flutter_secure_storage, tetapi dikirim lewat query string ?key= | M1, M5 | Tinggi |
| A2 | Isi catatan lokal (SQLite) | Tercadangkan otomatis melalui adb backup atau cloud backup sehingga dapat diekstrak | Tidak ada (allowBackup belum dinonaktifkan) | M8, M9 | Sedang |
| A3 | Lalu lintas jaringan (posts API dan AI API) | Penurunan ke HTTP cleartext atau penyadapan pada jaringan publik | Base URL memakai HTTPS, tetapi tidak ada network security config yang menolak cleartext secara eksplisit | M5 | Sedang |
| A4 | Log aplikasi | Request dan header ikut tercetak ke log perangkat oleh LogInterceptor yang aktif pada build release | Tidak ada pembatasan pada build release | M1, M6 | Sedang |
| A5 | Binary aplikasi (APK dan AAB) | Dibongkar untuk membaca logika, nama class, dan konfigurasi | Tidak ada obfuscation pada pipeline CI | M7 | Sedang |
| A6 | Data telemetry (Analytics dan Crashlytics) | Kebocoran data pribadi atau token melalui parameter event | MonitoringService.sanitizeParameters memblokir kunci sensitif | M6 | Rendah |
| A7 | Dependensi pihak ketiga | Paket usang atau tidak terpelihara membawa kerentanan | pubspec.lock mengunci versi, tetapi belum ada audit rutin | M2 | Sedang |
| A8 | Isi chat dan media yang dikirim ke AI | Data pribadi (NIK, nomor telepon) terkirim ke layanan eksternal | Deteksi NIK dan nomor telepon dengan dialog peringatan di ChatScreen | M6 | Rendah |

## 4. Prioritas Risiko

Risiko diprioritaskan berdasarkan kombinasi kemungkinan dan dampak:
1. Prioritas pertama: A1 (API key pada URL), karena kebocoran kredensial langsung memberi akses ke kuota dan layanan milik pengguna.
2. Prioritas kedua: A3 dan A2 (jaringan dan backup), karena perbaikannya murah dan berdampak luas.
3. Prioritas ketiga: A4 dan A5 (log dan binary), karena memperkecil permukaan serangan pada build release.
4. Risiko A6, A7, dan A8 ditangani dengan kontrol yang sudah ada dan dipantau melalui risk register.
