<div align="center">

<img src="docs/assets/banner.gif" alt="AMBANG" width="720">

### `> TRY OUT SKD CPNS // LEVEL UP SEBELUM HARI-H_`

![Flutter](https://img.shields.io/badge/FLUTTER-3.35+-467A4C?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/DART-3.8-2F3437?style=for-the-badge&logo=dart&logoColor=white)
![SQLite](https://img.shields.io/badge/LOCAL--FIRST-SQLITE-3F6E94?style=for-the-badge&logo=sqlite&logoColor=white)
![Firebase](https://img.shields.io/badge/AUTH-FIREBASE-E0B64A?style=for-the-badge&logo=firebase&logoColor=black)
![Android](https://img.shields.io/badge/ANDROID-6.0+-467A4C?style=for-the-badge&logo=android&logoColor=white)

🟩🟩🟩🟨🟨🟨🟦🟦🟦🟪🟪🟪🟧🟧🟧🟥🟥🟥🟩🟩🟩🟨🟨🟨🟦🟦🟦

**[ ⬇ UNDUH APK ](../../releases)** &nbsp;·&nbsp; **[ 📖 DOKUMENTASI ](docs/)** &nbsp;·&nbsp; **[ 🐞 LAPOR BUG ](../../issues)**

</div>

---

<h2><img src="docs/assets/sec_00.png" alt="00 APA ITU AMBANG?" height="44"></h2>

> [!TIP]
> **Ambang** = *nilai ambang batas*.
> Banyak peserta SKD CPNS gagal bukan karena skor totalnya kecil, tapi karena **satu subtes** (TWK / TIU / TKP) jatuh di bawah batas.
> Ambang menunjukkan **subtes mana yang menggagalkanmu, seberapa jauh jaraknya, dan topik apa yang harus dilatih**.

<div align="center">

<img src="docs/assets/ambang_bar.gif" alt="Ilustrasi tiga batang ambang" width="520">

</div>
<div align="center"><sub>↑ ilustrasi tiga batang ambang: garis kuning = batas, hijau = lolos, merah = kurang</sub></div>

---

<h2><img src="docs/assets/sec_01.png" alt="01 FITUR" height="44"></h2>

| | Modul | Keterangan |
|:-:|---|---|
| 🎮 | **Simulasi SKD** | 110 soal (30 TWK · 35 TIU · 45 TKP), 100 menit, format mirip CAT BKN |
| ⚡ | **Latihan cepat** | 10 soal acak, pembahasan langsung setelah menjawab |
| 🎯 | **Tiga batang ambang** | Skor vs batas tiap subtes + selisih dalam satuan soal |
| 🧠 | **Pembahasan** | Filter salah / kosong / ragu, bobot semua opsi TKP, lapor soal |
| 🎲 | **Soal acak** | Beda untuk tiap pengguna; soal yang belum pernah dijawab didahulukan |
| 📊 | **Statistik** | Akurasi per subtes & topik, tren skor, topik terlemah → langsung latih |
| 🔥 | **Api belajar** | Streak harian, target harian, soal harian, hitung mundur ujian |
| 🔔 | **Pengingat** | Notifikasi lokal harian, jam bisa diatur |
| 💾 | **Cadangan** | Ekspor / pulihkan riwayat belajar (JSON) |
| 🛡️ | **Tahan banting** | Jawaban tersimpan otomatis; aplikasi dimatikan paksa pun aman |

---

<h2><img src="docs/assets/sec_02.png" alt="02 ATURAN SKD" height="44"></h2>

| Subtes | Soal | Nilai maks | Passing grade |
|---|:-:|:-:|:-:|
| TWK | 30 | 150 | **65** |
| TIU | 35 | 175 | **80** |
| TKP | 45 | 225 | **166** |
| **Total** | **110** | **550** | semua subtes harus lolos |

Aturan dibaca dari `exam_config.json`, bukan ditulis di kode, jadi formasi lain cukup menambah konfigurasi.

---

<h2><img src="docs/assets/sec_03.png" alt="03 ARSITEKTUR" height="44"></h2>

```
┌───────────────────────────────┐
│  UI  (Flutter + Riverpod)     │
└──────────────┬────────────────┘
               │
┌──────────────▼────────────────┐        ┌────────────────────┐
│  Repository                   │◄───────┤  ambang_core       │
│  (Drift / SQLite lokal)       │        │  hitungSkor, timer,│
└──────────────┬────────────────┘        │  acak, statistik   │
               │                         └────────────────────┘
        ┌──────▼──────┐
        │  SQLite     │   soal · sesi · jawaban · skor
        └─────────────┘

  Firebase Auth ──► hanya untuk identitas (uid, nama, email)
```

**Local-first (ADR-001):** soal, jawaban, dan skor tidak pernah meninggalkan perangkat. Penilaian dijalankan di dalam aplikasi.

---

<h2><img src="docs/assets/sec_04.png" alt="04 TECH STACK" height="44"></h2>

| Lapisan | Teknologi |
|---|---|
| Framework | Flutter 3.35+ · Dart 3.8 |
| State | Riverpod |
| Navigasi | go_router |
| Database | Drift (SQLite) |
| Login | Firebase Auth + Google Sign-In |
| Notifikasi | flutter_local_notifications + timezone |
| Font | Plus Jakarta Sans · Source Serif 4 |

---

<h2><img src="docs/assets/sec_05.png" alt="05 QUICK START" height="44"></h2>

**Prasyarat:** Flutter SDK 3.35+, Android Studio (Android SDK), JDK 17, VS Code.

```bash
# 1. Ambil kode
git clone https://github.com/USERNAME/ambang.git
cd ambang

# 2. Setup awal (unduh font, pub get, gen kode Drift & l10n, jalankan tes)
powershell -ExecutionPolicy Bypass -File tool\setup.ps1     # Windows
bash tool/setup.sh                                           # macOS / Linux

# 3. Jalankan
cd app
flutter run
```

> [!NOTE]
> Kode hasil generator dan font **tidak** disimpan di repo. Skrip `setup` membuatnya ulang.

### Login Google (opsional)

```bash
dart pub global activate flutterfire_cli
cd app
flutterfire configure --project=<id-proyek> --platforms=android
```

Lalu daftarkan SHA-1 & SHA-256 di Firebase Console dan aktifkan penyedia Google.
Tanpa ini, aplikasi tetap jalan lewat **Masuk sebagai tamu**.

### Bangun APK

```bash
powershell -ExecutionPolicy Bypass -File tool\bangun_apk.ps1   # Windows
bash tool/bangun_apk.sh                                          # macOS / Linux
```

Hasil ada di `hasil/` beserta checksum SHA-256.

---

<h2><img src="docs/assets/sec_06.png" alt="06 STRUKTUR PROYEK" height="44"></h2>

```
ambang/
├─ app/              aplikasi Flutter
│  ├─ assets/        bank soal, konfigurasi ujian, ikon
│  ├─ lib/
│  │  ├─ core/       db, router, notifikasi, widget bersama
│  │  └─ features/   auth · catalog · exam · result · review
│  │                 history · stats · habit · backup · shell
│  └─ test/
├─ packages/core/    ambang_core: skor, timer, acak, statistik, tema
├─ tool/             skrip setup & build APK
└─ docs/             PRD, ADR-001, asumsi
```

---

<h2><img src="docs/assets/sec_07.png" alt="07 PENGUJIAN" height="44"></h2>

```bash
cd packages/core && flutter test
cd app           && flutter test
```

Logika penentu hasil (skor, ambang, jam, soal acak, streak, validasi) diuji tanpa database maupun UI. Vektor uji wajib:

| Kasus | TWK | TIU | TKP | Lulus |
|---|:-:|:-:|:-:|:-:|
| Semua kosong | 0 | 0 | 0 | ✘ |
| Tepat di batas | 65 | 80 | 166 | ✔ |
| TKP kurang 1 poin | 65 | 80 | 165 | ✘ |
| Total tinggi, TWK kurang | 60 | 175 | 225 | ✘ |
| Sempurna | 150 | 175 | 225 | ✔ |

---

<h2><img src="docs/assets/sec_08.png" alt="08 CATATAN & BATASAN" height="44"></h2>

> [!WARNING]
> - ⚠️ Data tersimpan **di perangkat**. Ganti HP berarti riwayat hilang, kecuali memakai fitur **Cadangkan**.
> - ⚠️ Kunci jawaban ada di database lokal, jadi skor bisa dipalsukan oleh pemilik perangkat. Cocok untuk latihan pribadi, **bukan** untuk kompetisi.
> - ⚠️ Bank soal 978 butir belum ditinjau pakar. Sebagian dibuat otomatis, jadi gunakan sebagai latihan, bukan rujukan resmi.
> - ⚠️ Lulus ambang batas **tidak** berarti lolos seleksi CPNS.
> - 📱 Versi iOS belum diuji.

---

<h2><img src="docs/assets/sec_09.png" alt="09 TIM" height="44"></h2>

> Tugas kelompok mata kuliah **Pemrograman Mobile**
> Program Studi Teknik Informatika · Fakultas Teknik · **Universitas Malikussaleh**
> Dosen pengampu: **Muqti Kamal**

| No | Nama | NIM |
|:-:|---|:-:|
| 1 | **Alam Fahlevi Pranata** | `240170076` |
| 2 | **Nazwa Dwi Kirani** | `240170083` |
| 3 | **Luthfiah Putri** | `240170084` |
| 4 | **Muthia Zahira** | `240170090` |
| 5 | **Rahma Fadhillah** | `240170095` |

---

<div align="center">

🟩🟩🟩🟨🟨🟨🟦🟦🟦🟪🟪🟪🟧🟧🟧🟥🟥🟥🟩🟩🟩🟨🟨🟨🟦🟦🟦

**`> GAME OVER? TIDAK. TRY AGAIN._`**

<sub>Dibuat dengan Flutter · Belajar dulu, ambang menyusul.</sub>

</div>
