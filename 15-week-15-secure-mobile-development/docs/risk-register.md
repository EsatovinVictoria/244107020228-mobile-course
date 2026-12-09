# Risk Register Offline Notes (Minggu 15)

Skala: kemungkinan dan dampak (Rendah, Sedang, Tinggi). Status: Ditutup (kontrol diterapkan dan diuji), Dikurangi (risiko sisa tetap ada), atau Diterima (keputusan sadar dengan justifikasi).

| ID | Risiko | Awal | Kontrol yang Diterapkan | Risiko Sisa | Status | Pemilik |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| RISK-001 | API key Gemini bocor melalui URL, log proxy, atau riwayat jaringan (SEC-001) | Tinggi | Kunci dipindah ke header x-goog-api-key; test memastikan tidak ada kunci pada URL | Rendah | Ditutup | Pengembang |
| RISK-002 | Isi catatan SQLite tidak terenkripsi dan terbaca pada perangkat yang di-root | Sedang | Backup dinonaktifkan (SEC-002); sandbox aplikasi Android membatasi akses normal | Sedang | Diterima | Pengembang |
| RISK-003 | Tidak ada certificate pinning pada koneksi ke API publik pihak ketiga | Rendah | HTTPS wajib, cleartext ditolak, hanya CA sistem yang dipercaya (SEC-002) | Rendah | Diterima | Pengembang |
| RISK-004 | Log jaringan membocorkan data pada build release (SEC-003) | Sedang | LogInterceptor hanya pada kDebugMode dan tanpa body | Rendah | Ditutup | Pengembang |
| RISK-005 | Binary mudah dianalisis (SEC-004) | Sedang | Obfuscation dan split-debug-info pada pipeline CI, simbol disimpan sebagai artefak | Sedang | Dikurangi | Pengembang |
| RISK-006 | Build release masih ditandatangani dengan debug key | Tinggi untuk distribusi publik | Distribusi dibatasi ke Firebase App Distribution untuk tester internal | Tinggi jika dipublikasikan | Terbuka (wajib ditutup sebelum rilis publik) | Pengembang |
| RISK-007 | Dependensi usang atau tidak terpelihara | Sedang | pubspec.lock mengunci versi; audit berkala dengan flutter pub outdated | Sedang | Dikurangi | Pengembang |
| RISK-008 | Data pribadi dikirim ke layanan AI eksternal | Sedang | Deteksi NIK dan nomor telepon dengan dialog peringatan; konten gambar dan audio tetap dikirim atas tindakan eksplisit pengguna | Sedang | Diterima | Pengembang |
| RISK-009 | Layar sensitif dapat ditangkap screenshot atau disalin ke clipboard | Rendah | Aplikasi tidak menampilkan token; API key ditampilkan hanya pada dialog pengaturan | Rendah | Diterima | Pengembang |

## Keputusan Menerima Risiko

1. RISK-002 (SQLite tidak terenkripsi): Catatan pada aplikasi ini adalah data pribadi tingkat internal, bukan kredensial. Risiko hanya terwujud pada perangkat yang di-root atau diakses secara fisik. Menambahkan SQLCipher menambah dependensi native, kompleksitas migrasi, dan risiko kehilangan data, sehingga tidak sebanding dengan dampaknya pada sprint ini. Ditinjau ulang bila aplikasi menyimpan data konfidensial.
2. RISK-003 (tanpa certificate pinning): Aplikasi memanggil domain publik milik pihak ketiga (jsonplaceholder dan googleapis) yang tidak dikendalikan pengembang. Modul menyarankan tidak mem-pin domain tersebut karena rotasi sertifikat di luar kendali dapat memutus akses seluruh pengguna.
3. RISK-008 (data ke layanan AI): Fitur AI memang bertujuan memproses teks, gambar, dan audio yang dipilih pengguna. Mitigasi berupa peringatan privasi sudah ada; menghilangkan risiko ini berarti menghapus fitur.
4. RISK-009 (screenshot dan clipboard): Aplikasi tidak menampilkan data berklasifikasi terbatas pada layar, sehingga FLAG_SECURE belum diwajibkan.

## Risiko Terbuka yang Wajib Ditutup Sebelum Rilis Publik

RISK-006 harus ditutup dengan keystore produksi yang disimpan di GitHub Actions Secrets dan hanya diinjeksikan pada workflow rilis bertag; tidak boleh ada keystore pada workflow pull request.
