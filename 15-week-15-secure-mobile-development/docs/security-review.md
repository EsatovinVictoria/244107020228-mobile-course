# Security Review Offline Notes (Minggu 15)

Review dilakukan pada aplikasi milik sendiri (versi 1.2.0+3), tanpa data pribadi asli dan tanpa kredensial produksi. Metode: inventaris aset, review statis kode dan konfigurasi Android, pencarian kata kunci sensitif, serta review awal berbantuan AI yang diverifikasi manual.

## 1. Inventaris Singkat

- Endpoint: https://jsonplaceholder.typicode.com (posts, data publik) dan https://generativelanguage.googleapis.com (Gemini API).
- Autentikasi: tidak ada login pengguna atau JWT; satu-satunya kredensial adalah API key Gemini yang dimasukkan pengguna dan disimpan di flutter_secure_storage.
- Data di perangkat: SQLite (catatan dan cache posts), SharedPreferences (mode gelap dan waktu terakhir dibuka, non-sensitif), secure storage (API key).
- Permission: INTERNET dan kamera/galeri melalui image_picker; google-services.json dikecualikan dari Git.

## 2. Temuan dan Perbaikan

### SEC-001: API key Gemini dikirim sebagai query string URL
| Field | Isi |
| :--- | :--- |
| Temuan | Tiga pemanggilan di lib/ai/ai_service.dart (ask, askStream, dan pemanggilan multimodal) memakai Uri.parse dengan parameter ?key= atau &key= yang berisi API key. |
| Bukti sebelum | Pencarian kode menunjukkan baris Uri.parse berisi $apiKey pada tiga lokasi; test test/ai_chat_test.dart sebelumnya justru mengharapkan request.url.queryParameters['key']. |
| Dampak | URL dapat tercatat pada log proxy, riwayat jaringan, atau alat debugging sehingga kunci bocor walau disimpan di secure storage. |
| Kemungkinan | Sedang. |
| Severity | Tinggi (OWASP M1 dan M5). |
| Mitigasi | Kunci dipindahkan ke header x-goog-api-key melalui satu fungsi _authHeaders; URL tidak lagi memuat kunci. |
| Verifikasi | test/ai_chat_test.dart kini memastikan header x-goog-api-key berisi kunci, parameter key tidak ada pada URL, dan string kunci tidak muncul di URL. |
| Status | Diperbaiki. |

### SEC-002: Manifest Android belum di-hardening
| Field | Isi |
| :--- | :--- |
| Temuan | AndroidManifest.xml tidak menonaktifkan backup, tidak menolak cleartext traffic secara eksplisit, dan tidak memiliki network security config. |
| Bukti sebelum | Tag application hanya memuat label, name, dan icon. |
| Dampak | Data lokal (SQLite) dapat ikut tercadangkan dan diekstrak; lalu lintas HTTP tanpa TLS tidak ditolak secara eksplisit oleh konfigurasi aplikasi. |
| Kemungkinan | Sedang. |
| Severity | Sedang (OWASP M8, M9, dan M5). |
| Mitigasi | Menambahkan android:allowBackup="false", android:usesCleartextTraffic="false", dan android:networkSecurityConfig yang menolak cleartext serta hanya mempercayai CA sistem (res/xml/network_security_config.xml). |
| Verifikasi | test/security_hardening_test.dart membaca manifest dan network config lalu memastikan semua atribut tersebut ada, tidak ada cleartext yang diizinkan, tidak ada trust anchor pengguna, dan tidak ada android:debuggable="true". |
| Status | Diperbaiki. |

### SEC-003: LogInterceptor Dio aktif pada build release
| Field | Isi |
| :--- | :--- |
| Temuan | lib/data/api_client.dart memasang LogInterceptor(requestBody: true) tanpa memeriksa mode build. |
| Bukti sebelum | Interceptor ditambahkan tanpa kondisi pada createDio(). |
| Dampak | Header dan body request ikut tercetak ke log perangkat pada build release dan dapat membocorkan data sensitif. |
| Kemungkinan | Sedang. |
| Severity | Sedang (OWASP M1 dan M6). |
| Mitigasi | createDio kini menerima enableLogging yang bawaannya kDebugMode; body request dan response tidak dicatat sama sekali. |
| Verifikasi | test/security_hardening_test.dart memastikan tidak ada LogInterceptor saat enableLogging bernilai false, dan saat aktif requestBody serta responseBody bernilai false. |
| Status | Diperbaiki. |

### SEC-004: Build release tanpa obfuscation
| Field | Isi |
| :--- | :--- |
| Temuan | Workflow .github/workflows/flutter-ci.yml membangun APK dan AAB tanpa --obfuscate. |
| Bukti sebelum | Perintah flutter build apk --release dan flutter build appbundle --release tanpa flag tambahan. |
| Dampak | Nama class dan simbol Dart mudah dibaca ketika binary dibongkar. |
| Kemungkinan | Sedang. |
| Severity | Sedang (OWASP M7). |
| Mitigasi | Menambahkan --obfuscate --split-debug-info=build/symbols pada kedua perintah build dan menyimpan folder simbol sebagai artefak CI untuk membaca stack trace produksi. |
| Verifikasi | Build release lokal dengan flag yang sama dijalankan hingga berhasil (lihat README). Obfuscation bukan enkripsi dan tidak menggantikan kontrol lain. |
| Status | Diperbaiki (risiko sisa dicatat di risk register). |

## 5. Hal yang Diperiksa dan Dinyatakan Aman

- Pencarian kata api_key, secret, password, dan token pada folder lib hanya menemukan nama variabel, kunci secure storage, dan daftar kata terlarang di MonitoringService; tidak ada nilai rahasia yang ditanam di kode (semua hasil adalah false positive setelah dibaca konteksnya).
- API key Gemini tersimpan di flutter_secure_storage, bukan SharedPreferences.
- SharedPreferences hanya menyimpan dark_mode dan last_opened_at (non-sensitif).
- google-services.json dikecualikan dari Git melalui .gitignore.
- Parameter event Analytics disaring oleh MonitoringService.sanitizeParameters.

## 6. Review Awal Berbantuan AI

Review awal dilakukan oleh asisten AI pada potongan kode ai_service.dart, api_client.dart, dan AndroidManifest.xml tanpa menyertakan nilai kunci, token, atau data pribadi (kode hanya berisi nama variabel).

Hipotesis AI dan hasil verifikasi manual:
| Hipotesis AI | Verifikasi | Keputusan |
| :--- | :--- | :--- |
| API key pada query string URL (M1/M5) | Terbukti pada tiga baris kode dan pada test lama | Diterima dan diperbaiki (SEC-001) |
| Manifest tanpa allowBackup=false dan network config (M8/M9/M5) | Terbukti pada isi AndroidManifest.xml | Diterima dan diperbaiki (SEC-002) |
| LogInterceptor aktif di release (M1/M6) | Terbukti pada api_client.dart | Diterima dan diperbaiki (SEC-003) |
| Perlu certificate pinning pada Dio | Aplikasi memakai http.Client dan Dio ke domain publik pihak ketiga yang tidak dikendalikan pengembang; modul menyatakan jangan mem-pin domain pihak ketiga | Ditolak; dicatat sebagai risiko yang diterima (RISK-003) |
| Perlu enkripsi tambahan untuk SQLite | Isi catatan bukan data terbatas (token atau kredensial) dan SQLCipher menambah ketergantungan serta kompleksitas | Ditolak untuk sprint ini; dicatat sebagai risiko yang diterima (RISK-002) |

Checklist verifikasi AI yang dipakai: setiap temuan dicocokkan dengan baris kode nyata, false positive dari pencarian kata kunci dibuang, dan setiap perbaikan dibuktikan dengan test otomatis atau build.
