# Ambang

Aplikasi try out SKD CPNS. Flutter, data lokal di Drift (SQLite), login Google lewat Firebase.

- Spesifikasi: [docs/PRD.md](docs/PRD.md)
- Keputusan arsitektur (lokal penuh): [docs/ADR-001-lokal-penuh.md](docs/ADR-001-lokal-penuh.md)
- Asumsi dan hal yang belum dikerjakan: [docs/ASSUMPTIONS.md](docs/ASSUMPTIONS.md)
- Menulis soal: [docs/CONTENT_GUIDE.md](docs/CONTENT_GUIDE.md)

**Status:** Tahap 0, Tahap 1 (inti ujian), dan Tahap 3 (statistik, latihan topik terlemah) selesai ditulis, **belum pernah dikompilasi** (lihat ASSUMPTIONS A-01). Langkah pertama Anda adalah menjalankan setup dan melaporkan galat bila ada.

## Menjalankan di VS Code

### Prasyarat

1. [Flutter SDK](https://docs.flutter.dev/get-started/install) 3.35 atau lebih baru. Cek dengan `flutter doctor` di terminal.
2. Untuk Android: Android Studio (SDK dan emulator) atau ponsel dengan USB debugging. Windows: aktifkan *Developer Mode*.
3. VS Code dengan ekstensi **Dart** dan **Flutter** (VS Code akan menawarkannya otomatis dari `.vscode/extensions.json`).

### Langkah

1. **Buka folder `ambang`** (akar repo, bukan `app/`) lewat *File > Open Folder*.
2. **Setup awal:** `Terminal > Run Task... > Setup awal`. Task ini mengunduh font, membuat folder `android/` dan `ios/`, menjalankan `pub get`, `gen-l10n`, `build_runner` (kode Drift), lalu seluruh test.
   Tanpa task: `bash tool/setup.sh` (macOS/Linux) atau `powershell -ExecutionPolicy Bypass -File tool/setup.ps1` (Windows).
3. **Pilih perangkat** di pojok kanan bawah VS Code (emulator atau ponsel).
4. **Tekan F5** dan pilih konfigurasi **Ambang (debug)**.

Pertama kali dijalankan, aplikasi menampilkan layar masuk. Selama Firebase belum diatur (langkah di bawah), tersedia tombol **Masuk sebagai tamu (pengembangan)** agar Anda bisa langsung mencoba ujian.

### Menu admin

Mode debug otomatis menampilkan **menu ⋮ > Admin soal**. Untuk build rilis, jalankan lewat **Ambang (debug, dengan menu admin)** atau `flutter run --dart-define=ADMIN_EMAILS=email@anda.com`.

## Mencoba lewat Chrome (tanpa emulator)

Untuk laptop yang berat menjalankan emulator:

1. Sekali saja: `powershell -ExecutionPolicy Bypass -File tool/siapkan_web.ps1` (macOS/Linux: `bash tool/siapkan_web.sh`). Ini membuat folder `web/` dan mengunduh `sqlite3.wasm` + `drift_worker.js`.
2. Tekan **F5**, pilih **Ambang (Chrome)**. Port dikunci ke 5555.
3. Di layar masuk pakai **Masuk sebagai tamu**.

Catatan: di Chrome database ada di penyimpanan browser **per alamat+port** (`localhost:5555`), bukan berkas. Data hilang bila kamu menghapus data situs, memakai jendela incognito, atau mengganti port. Login Google di web butuh konfigurasi Firebase web tambahan; untuk uji ujian cukup mode tamu. Ini hanya untuk pengembangan; tampilan dan alur sama dengan di HP.

## Login Google (Firebase)

1. Di [console.firebase.google.com](https://console.firebase.google.com) buat proyek, lalu **Authentication > Sign-in method > Google > aktifkan**.
2. Di terminal:
   ```bash
   dart pub global activate flutterfire_cli
   cd app
   flutterfire configure      # pilih proyek, centang Android (dan iOS)
   ```
   Perintah ini menimpa `app/lib/firebase_options.dart` dan menambahkan berkas konfigurasi platform.
3. **Android:** ambil sidik jari debug lalu daftarkan di Firebase (*Project settings > aplikasi Android > Add fingerprint*, SHA-1 **dan** SHA-256):
   ```bash
   cd app/android
   ./gradlew signingReport          # Windows: gradlew signingReport
   ```
   Jalankan `flutterfire configure` lagi supaya `google-services.json` terbarui.
   Bila build mengeluh soal `minSdk`, set `minSdk = 23` di `app/android/app/build.gradle(.kts)`.
4. **iOS:** tambahkan `REVERSED_CLIENT_ID` dari `GoogleService-Info.plist` sebagai URL scheme di `ios/Runner/Info.plist`.

Firebase hanya dipakai untuk identitas. `uid` akun menjadi pemilik data lokal; tidak ada soal, jawaban, atau skor yang dikirim ke Firebase.

## Menambah soal

**Soal awal (aset).** Edit `app/assets/soal_seed.json` lalu jalankan ulang aplikasi. Perubahan isi berkas terdeteksi lewat hash dan dimuat otomatis; soal berstatus terbit. Hanya satu query kecil saat start-up bila berkas tidak berubah.

**Seeder admin (tanpa rilis ulang).** `Profil > Admin`:

| Tab | Fungsi |
|---|---|
| Impor | Pilih berkas `.json` atau tempel isinya. Format JSON sama dengan `soal_seed.json` (array, `{"soal": [...]}`, atau satu objek), atau **CSV** dengan kolom `id, subtes, topik, level, stem, penjelasan, opsi_a..opsi_e, bobot_a..bobot_e` (opsional `sumber`, `status`). Atomik: jika satu soal bermasalah, **tidak ada yang tersimpan** dan setiap baris bermasalah dilaporkan. Soal masuk berstatus *ditinjau*. |
| Bank soal | Lihat soal, filter subtes, **soal baru / ubah soal lewat editor**, ubah status. Soal harus berstatus **terbit** agar bisa dipakai paket. |
| Laporan | Antrean soal yang dilaporkan lewat tombol *Laporkan soal* di layar pembahasan. |
| Paket | Rakit paket simulasi penuh (110 soal, butuh ≥30 TWK, ≥35 TIU, ≥45 TKP terbit), per subtes, atau per topik. Juga tombol memuat ulang soal contoh. |

Aturan validasi: tepat 5 opsi A sampai E; TWK/TIU satu opsi bernilai 5, sisanya 0; TKP bobot 1 sampai 5 tanpa duplikat; `penjelasan` wajib; `topik` harus ada di `kDaftarTopik` (`packages/core/lib/content/daftar_topik.dart`).

## Statistik dan latihan topik

Ikon grafik di beranda membuka **Statistik**: tren akurasi 20 sesi terakhir, akurasi per subtes dan per topik, serta tiga topik terlemah dengan tombol **Latih**. Layar hasil juga punya tombol **Latih topik terlemah**. Latihan topik memakai soal terbit pada topik itu (maks. 15) dan tidak muncul di katalog paket. Definisi ada di ASSUMPTIONS A-16 sampai A-20.

## Profil, streak, dan soal harian

Di beranda ada ringkasan: hitung mundur ke tanggal ujian (isi di **Profil**), streak hari belajar, progres target soal hari ini, dan tombol **Kerjakan soal harian**. Definisi ada di ASSUMPTIONS A-26 sampai A-29.

## Membuat APK untuk dibagikan

Satu perintah (setelah Flutter terpasang dan HP/teman mengizinkan "pasang dari sumber tidak dikenal"):

- Windows: `powershell -ExecutionPolicy Bypass -File tool/bangun_apk.ps1`
- macOS/Linux: `bash tool/bangun_apk.sh`

Hasilnya di folder `hasil/` beserta SHA-256-nya. Secara bawaan satu APK universal (jalan di semua HP Android 6.0 ke atas, ukuran lebih besar). Tambahkan `-PerArsitektur` (`--per-arsitektur` di bash) untuk 3 APK lebih kecil; untuk HP modern pakai yang `arm64-v8a`. `-EmailAdmin email@anda.com` (`--admin`) menampilkan menu Admin di build itu. Tanpa Firebase, pengguna masuk lewat tombol tamu. APK ditandatangani dengan kunci debug (cukup untuk dibagikan, bukan untuk toko aplikasi); Android mungkin menampilkan peringatan Play Protect, pilih *Tetap pasang*.

iPhone: tidak bisa dibuat dari Windows; butuh Mac dengan Xcode dan akun Apple.

## Cadangan riwayat

Ganti ponsel? Di ponsel lama: **menu ⋮ > Cadangkan riwayat** (simpan berkas JSON). Di ponsel baru, setelah soal termuat: **menu ⋮ > Pulihkan riwayat**. Detail di ASSUMPTIONS A-25.

## Struktur

```
app/                  aplikasi Flutter
  assets/             soal_seed.json, exam_config.json
  lib/core/           db (Drift), l10n, router, providers, startup
  lib/features/       auth, catalog, exam, result, review, history, stats, admin
packages/core/        tema/design tokens, skoring, jam aman, perakit paket, validasi soal
tool/                 setup dan unduh font
docs/                 PRD, ADR, asumsi, panduan konten
```

Logika yang menentukan hasil (skor, ambang, selisih, jam, perakit paket) ada di `packages/core` dan diuji unit tanpa database atau UI.

## Perintah

| Tujuan | Perintah |
|---|---|
| Test logika inti | `cd packages/core && flutter test` |
| Test aplikasi (butuh sqlite3 sistem) | `cd app && flutter test` |
| Regenerasi kode Drift | `cd app && dart run build_runner build --delete-conflicting-outputs` |
| Regenerasi teks UI | `cd app && flutter gen-l10n` |
| Ubah skema database | edit `app/lib/core/db/tables.dart`, naikkan `schemaVersion`, tulis migrasi di `app_database.dart`, jalankan build_runner |

## Definition of Done Tahap 1

| Kriteria PRD | Cakupan |
|---|---|
| Satu paket dikerjakan sampai selesai | `data_lokal_test.dart` (24 soal contoh sebagai fixture), `paket_acak_test.dart`; simulasi 110 soal acak kini tersedia dari bank 978 soal |
| Aplikasi dimatikan paksa lalu dibuka lagi: jawaban kembali | Setiap jawaban langsung ke SQLite; diuji di `data_lokal_test.dart`. **Uji manual di perangkat**: jawab beberapa soal, matikan paksa, buka, tekan *Lanjutkan*. |
| Test vector skoring Bagian 8 lulus | `packages/core/test/hitung_skor_test.dart` |
| Kunci tidak dikirim ke klien | Tidak berlaku (ADR-001) |

## Jika ada galat

| Gejala | Penyebab dan perbaikan |
|---|---|
| `app_database.g.dart` tidak ditemukan | Jalankan task *Generate kode Drift (sekali)*. |
| `l10n/gen/app_localizations.dart` tidak ditemukan | Jalankan task *Generate lokalisasi*. |
| `unable to find asset PlusJakartaSans...` | Jalankan `tool/ambil_font.*`. Bila unduhan 404, ambil font dari fonts.google.com dan beri nama sesuai `packages/core/pubspec.yaml`. |
| Google Sign-In gagal, kode 10 (`ApiException: 10`) | SHA-1/SHA-256 debug belum didaftarkan di Firebase (langkah 3 di atas). |
| Test aplikasi: sqlite3 tidak ditemukan | Linux: `sudo apt install libsqlite3-dev`. Windows: letakkan `sqlite3.dll` di PATH. |
| Konflik versi paket | `flutter pub upgrade --major-versions`, lalu perbaiki API yang berubah. |
# ambang
