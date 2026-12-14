# Ambang: PRD Aplikasi Try Out SKD CPNS

Versi 2.0 (siap dikerjakan bertahap) | Flutter | 5 Desember 2026

> Dokumen ini ditulis agar dapat dipakai langsung oleh pengembang dan agen coding. Mulai dari Bagian 0.

> **Perubahan arsitektur (6 Des 2026):** soal, jawaban, dan skor kini lokal (Drift/SQLite), login Google tetap Firebase, Supabase tidak dipakai. Lihat [ADR-001](ADR-001-lokal-penuh.md). Bagian 3, 6, 7, aturan R1/R2/R4, Tahap 4 dan Tahap 6 yang bergantung server **tidak lagi berlaku apa adanya**.

---

## 0. Cara membaca dokumen ini

Dokumen ini ditulis agar bisa dibaca manusia dan agen coding (Claude Code atau sejenisnya). Setiap kebutuhan punya ID, prioritas, dan kriteria penerimaan yang bisa diuji.

**Untuk agen coding, ikuti urutan ini:**

1. Baca Bagian 0 sampai 3 sampai selesai sebelum menulis kode.
2. Kerjakan **satu tahap dalam satu waktu** (Bagian 4). Jangan mulai tahap berikutnya sebelum *Definition of Done* tahap sekarang terpenuhi.
3. Rujuk Bagian 5 sampai 9 untuk detail. Rujuk Bagian 12 untuk format dan contoh soal.
4. Jika ada hal yang tidak jelas, tulis asumsi di `docs/ASSUMPTIONS.md` dan lanjutkan. Jangan menebak diam-diam.

**Konvensi ID:** `F-xxx` kebutuhan fungsional, `T-xxx` tugas, `NF-xxx` non-fungsional. Prioritas: **P0** wajib, **P1** penting, **P2** bisa menyusul.

**Aturan yang tidak boleh dilanggar:**

| # | Aturan | Alasan |
|---|---|---|
| R1 | Kunci jawaban dan bobot TKP tidak pernah dikirim ke klien selama sesi `in_progress`. | Mencegah kebocoran dan kecurangan. |
| R2 | Skoring hanya dihitung di server. Klien hanya menampilkan. | Satu sumber kebenaran. |
| R3 | Jumlah soal, durasi, poin, dan passing grade dibaca dari tabel `exam_config`, bukan ditulis di kode. | Aturan SKD bisa berubah tiap tahun. |
| R4 | Timer dihitung dari `expires_at` di server, bukan hitung mundur lokal semata. | Tahan terhadap aplikasi di-background atau jam perangkat diubah. |
| R5 | Jawaban ditulis ke penyimpanan lokal lebih dulu, lalu disinkronkan. | Jawaban tidak hilang saat koneksi putus atau aplikasi tertutup. |
| R6 | Semua teks UI berbahasa Indonesia, sentence case, lewat file lokalisasi. | Konsistensi dan kemudahan revisi. |
| R7 | Warna, font, dan jarak hanya dari design tokens di Bagian 9. | Mencegah tampilan generik dan tidak konsisten. |

---

## 1. Ringkasan produk

**Nama kerja:** Ambang (merujuk pada *nilai ambang batas* SKD).

**Masalah.** Banyak peserta SKD CPNS gugur bukan karena nilai total rendah, tetapi karena salah satu subtes (TWK, TIU, atau TKP) berada di bawah ambang batasnya. Latihan yang ada umumnya hanya memberi satu angka total, tanpa memperlihatkan jarak ke ambang tiap subtes.

**Solusi.** Aplikasi try out yang meniru format SKD berbasis CAT BKN: jumlah soal, durasi, dan skoring sama, dengan hasil yang menampilkan posisi peserta terhadap **tiga ambang batas** sekaligus, lalu menunjukkan topik mana yang paling perlu dilatih.

**Pengguna utama:** lulusan baru yang pertama kali ikut CPNS, peserta yang mengulang, dan pekerja/honorer yang belajar di sela waktu kerja.

**Metrik keberhasilan (6 bulan setelah rilis):**

| Metrik | Target |
|---|---|
| Retensi hari ke-7 | 25% atau lebih |
| Try out penuh selesai per pengguna aktif per bulan | 3 atau lebih |
| Konversi gratis ke berbayar | 5% atau lebih |
| Sesi bebas crash | 99,5% atau lebih |
| Rating toko aplikasi | 4,5 atau lebih |

---

## 2. Aturan SKD (disimpan sebagai konfigurasi)

Acuan: ketentuan SKD CPNS 2026 (KepmenPANRB Nomor 674 Tahun 2026) sebagaimana dilaporkan media nasional. **Verifikasi ulang ke sumber resmi KemenPANRB/BKN sebelum rilis dan setiap periode seleksi.**

| Subtes | Jumlah soal | Nilai maksimal | Passing grade (formasi umum) | Setara |
|---|---|---|---|---|
| TWK (Tes Wawasan Kebangsaan) | 30 | 150 | 65 | minimal 13 benar |
| TIU (Tes Intelegensia Umum) | 35 | 175 | 80 | minimal 16 benar |
| TKP (Tes Karakteristik Pribadi) | 45 | 225 | 166 | rata-rata sekitar 3,69 per soal |
| **Total** | **110** | **550** | | |

- Durasi simulasi penuh: **100 menit** (nilai default, bisa diubah di konfigurasi).
- TWK dan TIU: benar = 5 poin, salah atau kosong = 0.
- TKP: tiap opsi punya bobot 1 sampai 5, kosong = 0.
- Peserta **lulus ambang batas** hanya jika ketiga subtes memenuhi batasnya sekaligus. Total tinggi tidak menutupi satu subtes yang kurang.
- Lulus ambang batas belum berarti lolos ke tahap berikutnya: peserta masih diperingkat berdasarkan nilai SKD pada formasi yang dilamar. Aplikasi tidak boleh menjanjikan kelulusan.
- Formasi khusus (cum laude, diaspora, dokter, dan lain-lain) punya aturan ambang batas berbeda. Sediakan sebagai **profil konfigurasi** tambahan, bukan percabangan kode.

---

## 3. Keputusan teknis

Ini default yang disarankan. Ubah bagian ini bila Anda memilih lain, supaya agen coding tidak bingung.

| Lapisan | Pilihan | Alasan |
|---|---|---|
| Aplikasi mobile | Flutter 3.x, Dart 3.x, Android dan iOS | Permintaan proyek |
| State management | Riverpod (`flutter_riverpod`, `riverpod_generator`) | Mudah diuji, tidak bergantung `BuildContext` |
| Navigasi | `go_router` | Deep link dan guard autentikasi |
| Model data | `freezed` dan `json_serializable` | Imutabel, aman tipe |
| Database lokal | `drift` (SQLite) | Jawaban sesi aktif tahan crash dan offline |
| Jaringan dan backend | Supabase: Postgres, Auth, Row Level Security, Edge Functions, Storage | Data relasional cocok untuk analitik skor; skoring server lewat fungsi |
| Pembayaran | Midtrans (QRIS, e-wallet, VA) dan in-app purchase sesuai kebijakan toko | Metode bayar lokal |
| Notifikasi | Firebase Cloud Messaging | Standar |
| Analitik dan crash | Firebase Analytics dan Crashlytics | Standar |
| Grafik | `fl_chart` untuk tren; batang ambang digambar dengan `CustomPainter` | Lihat Bagian 9 |
| Rumus | `flutter_math_fork` | Soal numerik |
| Panel admin | Flutter Web dalam repo yang sama | Berbagi model dan tema |

---

## 4. Tahap pengembangan

Setiap tahap harus menghasilkan sesuatu yang bisa dijalankan dan diuji. Perkiraan durasi untuk tim 2 sampai 3 pengembang; sesuaikan dengan tim Anda.

### Tahap 0 — Fondasi (1 sampai 2 minggu)

**Tujuan:** repo, tema, skema database, dan bank soal awal siap.

| ID | Tugas |
|---|---|
| T-001 | Buat monorepo: `app/` (mobile), `admin/` (web), `packages/core` (model, skoring, tema). |
| T-002 | Siapkan CI: `flutter analyze`, `flutter test`, build debug Android. |
| T-003 | Implementasi design tokens dan `ThemeData` sesuai Bagian 9, termasuk font Plus Jakarta Sans dan Source Serif 4 sebagai aset. |
| T-004 | Buat skema database dan RLS sesuai Bagian 6. `question_keys` tertutup untuk klien. |
| T-005 | Impor bank soal awal dari `soal_seed.json` (lihat Lampiran A) ke tabel `questions`. |
| T-006 | Isi `exam_config` untuk profil `skd_cpns_2026_umum`. |

**Definition of Done:** `flutter test` hijau; aplikasi kosong berjalan dengan tema benar; query klien ke `question_keys` ditolak.

### Tahap 1 — Inti ujian (4 sampai 5 minggu) — MVP

**Tujuan:** peserta bisa login, mengerjakan satu simulasi SKD penuh, dan melihat hasil serta pembahasan.

| ID | Tugas | Rujukan |
|---|---|---|
| T-101 | Autentikasi email dan Google | F-101 sampai F-104 |
| T-102 | Katalog paket dan detail paket | F-201 sampai F-203 |
| T-103 | Mesin ujian: sesi, timer, navigasi, tandai ragu | F-301 sampai F-310 |
| T-104 | Penyimpanan jawaban lokal (drift) dan sinkronisasi | F-306, F-307 |
| T-105 | RPC `start_attempt`, `save_answers`, `submit_attempt` dan job auto-submit | Bagian 7 |
| T-106 | Skoring server dan pengecekan tiga ambang batas | Bagian 8 |
| T-107 | Halaman hasil dengan tiga batang ambang | F-401 sampai F-403 |
| T-108 | Halaman pembahasan | F-404, F-405 |
| T-109 | Riwayat try out | F-406 |

**Definition of Done:**
- Satu paket 110 soal bisa dikerjakan sampai selesai, termasuk skenario aplikasi dimatikan paksa di tengah sesi lalu dibuka lagi.
- Semua test vector Bagian 8 lulus.
- Respons API selama sesi tidak mengandung kunci jawaban (ada test otomatis untuk ini).

**Tidak termasuk:** pembayaran, statistik lanjutan, leaderboard.

### Tahap 2 — Konten dan panel admin (3 sampai 4 minggu)

**Tujuan:** tim konten bisa menambah dan menerbitkan soal tanpa bantuan developer.

| ID | Tugas |
|---|---|
| T-201 | Panel admin web: login admin, daftar soal, filter subtes/topik/level/status. |
| T-202 | Editor soal: teks kaya, unggah gambar, 5 opsi, bobot (TWK/TIU: 5 atau 0; TKP: 1 sampai 5 tanpa duplikat), pembahasan. |
| T-203 | Impor massal CSV/JSON dengan validasi (format di Bagian 12). |
| T-204 | Alur status soal: `draft`, `review`, `published`, `retired`. Penerbit harus berbeda dari penulis. |
| T-205 | Perakit paket: manual (berdasarkan *blueprint* dikeluarkan dari lingkup, A-11). |
| T-206 | Fitur lapor soal di aplikasi dan antrean laporan di admin. |

**Definition of Done:** admin non-teknis bisa memasukkan 20 soal dari CSV, merakit satu paket, menerbitkannya, dan paket itu muncul di aplikasi.

### Tahap 3 — Analitik belajar (3 minggu)

| ID | Tugas |
|---|---|
| T-301 | Statistik per subtes dan per topik (akurasi, waktu per soal). |
| T-302 | Grafik tren skor dan jarak ke ambang batas. |
| T-303 | Rekomendasi latihan: topik dengan akurasi terendah. |
| T-304 | Latihan per topik dan soal harian. |
| T-305 | ~~Pengingat belajar (notifikasi lokal dan FCM)~~ dikeluarkan dari lingkup; streak dikerjakan. |

**Definition of Done:** setelah dua try out, pengguna melihat tiga topik terlemah dan bisa langsung memulai latihan dari sana.

### Tahap 4 — Monetisasi (2 sampai 3 minggu)

| ID | Tugas |
|---|---|
| T-401 | Model akses: paket gratis, paket berbayar, langganan. |
| T-402 | Integrasi pembayaran dan webhook; akses terbuka otomatis setelah bayar. |
| T-403 | Voucher dan riwayat transaksi. |
| T-404 | Kepatuhan kebijakan toko aplikasi untuk konten digital. |

**Definition of Done:** pembelian di lingkungan sandbox membuka paket tanpa campur tangan manual; pembayaran gagal atau kedaluwarsa tidak membuka akses.

### Tahap 5 — Beta dan rilis (3 sampai 4 minggu)

| ID | Tugas |
|---|---|
| T-501 | Beta tertutup 100 sampai 300 pengguna. |
| T-502 | Analisis butir soal dan perbaikan soal bermasalah (Bagian 12.4). |
| T-503 | Uji beban: 1.000 sesi serentak tanpa kehilangan jawaban. |
| T-504 | Kebijakan privasi, fitur hapus akun, kesiapan UU PDP. |
| T-505 | Rilis Play Store dan App Store. |

### Tahap 6 — Pertumbuhan (berkelanjutan)

Leaderboard per paket, try out serentak terjadwal, mode offline penuh, simulasi SKB per jabatan, rekomendasi belajar berbantuan AI (dengan peninjauan manusia untuk konten soal).

---

## 5. Spesifikasi fungsional

### 5.1 Akun (F-1xx)

| ID | Kebutuhan | P | Tahap | Kriteria penerimaan |
|---|---|---|---|---|
| F-101 | Daftar dan masuk dengan email dan kata sandi | P0 | 1 | Kata sandi minimal 8 karakter; verifikasi email; kesalahan menjelaskan apa yang harus diperbaiki |
| F-102 | Masuk dengan Google (dan Apple di iOS) | P0 | 1 | Akun yang sama tidak terduplikasi bila email sama |
| F-103 | Atur ulang kata sandi | P0 | 1 | Tautan berlaku terbatas |
| F-104 | Profil: nama, target formasi, tanggal ujian | P1 | 1 | Hitung mundur hari ke ujian tampil di beranda bila tanggal diisi |
| F-105 | Hapus akun dan seluruh data | P0 | 5 | Data pribadi terhapus dalam waktu yang dinyatakan di kebijakan privasi |

### 5.2 Katalog (F-2xx)

| ID | Kebutuhan | P | Tahap | Kriteria penerimaan |
|---|---|---|---|---|
| F-201 | Daftar paket dengan filter (jenis, level, gratis/berbayar) | P0 | 1 | Status tiap paket jelas: belum dikerjakan, sedang berjalan, selesai, terkunci |
| F-202 | Detail paket: jumlah soal, durasi, aturan, riwayat skor saya | P0 | 1 | Tombol utama berubah: Mulai, Lanjutkan, atau Buka paket |
| F-203 | Jenis paket: Simulasi SKD penuh, Per subtes, Per topik | P0 | 1 | Simulasi penuh selalu 110 soal sesuai konfigurasi |

### 5.3 Mesin ujian (F-3xx)

| ID | Kebutuhan | P | Tahap | Kriteria penerimaan |
|---|---|---|---|---|
| F-301 | Sesi dibuat di server dengan `started_at` dan `expires_at` | P0 | 1 | Dua sesi aktif pada paket yang sama untuk satu pengguna ditolak |
| F-302 | Timer global dari `expires_at` | P0 | 1 | Setelah aplikasi di-background 5 menit, sisa waktu selisih paling besar 2 detik |
| F-303 | Navigasi bebas antar soal dan grid nomor | P0 | 1 | Grid menampilkan status: belum dijawab, terjawab, ragu-ragu |
| F-304 | Tandai ragu-ragu | P0 | 1 | Tanda bertahan selama sesi dan tampil di grid dan ringkasan |
| F-305 | Ubah jawaban kapan saja sebelum kumpul | P0 | 1 | Jawaban terakhir yang dipakai |
| F-306 | Autosave lokal setiap perubahan | P0 | 1 | Matikan paksa aplikasi lalu buka lagi: semua jawaban kembali |
| F-307 | Sinkron ke server berkala dan saat kumpul | P0 | 1 | Gagal kirim tidak menghentikan ujian; ada penanda "belum terkirim" yang tidak menakutkan |
| F-308 | Kumpul manual dengan ringkasan (terjawab, kosong, ragu) | P0 | 1 | Dialog konfirmasi menyebut jumlah soal kosong |
| F-309 | Kumpul otomatis saat waktu habis | P0 | 1 | Berjalan juga bila aplikasi tertutup (job server di `expires_at`) |
| F-310 | Mode **Simulasi** (tanpa pembahasan sampai selesai) dan **Latihan** (pembahasan setelah menjawab) | P0 | 1 | Mode Simulasi tidak memuat penjelasan dalam respons soal |
| F-311 | ~~Soal bergambar, tabel, dan rumus~~ (dikeluarkan dari lingkup, lihat ASSUMPTIONS A-24) | P1 | 1 | Gambar dimuat sebelum soal ditampilkan; ada tempat tetap agar tata letak tidak melompat |
| F-312 | Pengacakan urutan soal dalam subtes dan urutan opsi | P1 | 1 | Urutan disimpan per sesi agar konsisten saat dilanjutkan |

### 5.4 Hasil dan pembahasan (F-4xx)

| ID | Kebutuhan | P | Tahap | Kriteria penerimaan |
|---|---|---|---|---|
| F-401 | Tiga batang ambang untuk TWK, TIU, TKP | P0 | 1 | Tiap batang menampilkan skor, batas, dan selisih; status lulus per subtes |
| F-402 | Total skor dan status keseluruhan | P0 | 1 | Status "memenuhi ambang batas" hanya jika ketiganya terpenuhi |
| F-403 | Selisih ke ambang dalam satuan soal | P1 | 1 | Contoh: "TIU kurang 10 poin, setara 2 soal benar" |
| F-404 | Pembahasan tiap soal: jawaban Anda, kunci, penjelasan | P0 | 1 | Untuk TKP tampil bobot semua opsi |
| F-405 | Filter pembahasan: semua, salah, kosong, ragu | P1 | 1 | Filter tidak mengubah nomor soal asli |
| F-406 | Riwayat try out dan perbandingan antar percobaan | P1 | 1 | Daftar urut terbaru |

### 5.5 Analitik dan kebiasaan (F-5xx, F-6xx)

| ID | Kebutuhan | P | Tahap |
|---|---|---|---|
| F-501 | Akurasi per subtes dan per topik | P1 | 3 |
| F-502 | Waktu rata-rata per soal dan per subtes | P1 | 3 |
| F-503 | Tren skor dari waktu ke waktu | P1 | 3 |
| F-504 | Rekomendasi topik terlemah | P1 | 3 |
| F-601 | Soal harian dan target harian | P1 | 3 |
| F-602 | Streak ~~dan pengingat belajar~~ (pengingat dikeluarkan dari lingkup, A-29) | P2 | 3 |

### 5.6 Pembayaran (F-7xx)

| ID | Kebutuhan | P | Tahap |
|---|---|---|---|
| F-701 | Beli per paket dan langganan | P0 | 4 |
| F-702 | Metode bayar lokal dan in-app purchase | P0 | 4 |
| F-703 | Voucher | P1 | 4 |
| F-704 | Riwayat transaksi dan bukti bayar | P1 | 4 |

### 5.7 Panel admin (F-8xx)

| ID | Kebutuhan | P | Tahap |
|---|---|---|---|
| F-801 | CRUD soal dengan validasi bobot | P0 | 2 |
| F-802 | Impor massal dengan laporan baris bermasalah | P0 | 2 |
| F-803 | Perakit paket manual (~~blueprint~~ dikeluarkan dari lingkup) | P0 | 2 |
| F-804 | Alur review dan penerbitan | P0 | 2 |
| F-805 | Antrean laporan soal | P1 | 2 |
| F-806 | Laporan analisis butir soal | P1 | 5 |

---

## 6. Model data

```sql
create table exam_config (
  id text primary key,                 -- 'skd_cpns_2026_umum'
  nama text not null,
  durasi_menit int not null default 100,
  jumlah_twk int not null default 30,
  jumlah_tiu int not null default 35,
  jumlah_tkp int not null default 45,
  poin_benar int not null default 5,   -- TWK dan TIU
  pg_twk int not null,                 -- 65
  pg_tiu int not null,                 -- 80
  pg_tkp int not null,                 -- 166
  sumber text, berlaku_tahun int
);

create table questions (
  id text primary key,                 -- 'twk-0001'
  subtes text not null check (subtes in ('TWK','TIU','TKP')),
  topik text not null,                 -- 'pilar_negara.pancasila'
  level text not null check (level in ('mudah','sedang','sulit')),
  stem text not null,
  stem_media text,                     -- path gambar bila ada
  penjelasan text not null,
  sumber text not null default 'original',
  status text not null default 'draft'
    check (status in ('draft','review','published','retired')),
  penulis uuid, peninjau uuid,
  versi int not null default 1
);

create table question_options (
  question_id text references questions(id),
  label char(1) check (label in ('A','B','C','D','E')),
  teks text not null,
  media text,
  primary key (question_id, label)
);

-- RLS: TIDAK ada policy untuk role klien. Hanya fungsi server yang membaca.
create table question_keys (
  question_id text references questions(id),
  label char(1),
  bobot int not null check (bobot between 0 and 5),
  primary key (question_id, label)
);

create table packages (
  id uuid primary key, judul text, jenis text, exam_config_id text references exam_config(id),
  akses text check (akses in ('gratis','berbayar')), blueprint jsonb, status text
);
create table package_questions (package_id uuid, question_id text, urutan int,
  primary key (package_id, question_id));

create table attempts (
  id uuid primary key, user_id uuid not null, package_id uuid not null,
  exam_config_id text not null, mode text check (mode in ('simulasi','latihan')),
  status text check (status in ('in_progress','submitted','auto_submitted','scored','expired')),
  started_at timestamptz not null, expires_at timestamptz not null, submitted_at timestamptz
);
create table attempt_answers (
  attempt_id uuid, question_id text, label char(1), ragu boolean default false,
  detik int default 0, updated_at timestamptz default now(),
  primary key (attempt_id, question_id)
);
create table scores (
  attempt_id uuid primary key,
  twk int, tiu int, tkp int, total int, lulus_ambang boolean,
  benar_twk int, benar_tiu int, kosong int, persentil numeric
);
```

Tabel lain: `users_profile`, `bookmarks`, `question_reports`, `orders`, `subscriptions`, `vouchers`, `daily_questions`.

---

## 7. Kontrak API (fungsi server)

| Fungsi | Masukan | Keluaran | Catatan |
|---|---|---|---|
| `start_attempt` | `package_id`, `mode` | `attempt_id`, `expires_at`, daftar soal **tanpa kunci**, urutan soal dan opsi | Menolak jika paket terkunci atau sudah ada sesi aktif |
| `save_answers` | `attempt_id`, daftar `{question_id, label, ragu, detik}` | `saved_at` | Idempoten; tolak bila `expires_at` terlewat melebihi toleransi 10 detik |
| `submit_attempt` | `attempt_id` | `score_id` | Hitung skor, simpan, ubah status |
| `get_result` | `attempt_id` | skor, status ambang per subtes (persentil dikeluarkan dari lingkup) | Hanya pemilik sesi |
| `get_review` | `attempt_id` | soal, jawaban pengguna, kunci/bobot, penjelasan | Hanya setelah status `submitted` atau lebih |
| `report_question` | `question_id`, `alasan`, `catatan` | `ok` | |

Job terjadwal `auto_submit_expired` berjalan tiap menit dan mengumpulkan sesi yang melewati `expires_at`.

---

## 8. Algoritma skoring

```dart
ScoreResult hitungSkor({
  required List<Jawaban> jawaban,              // dari attempt_answers
  required Map<String, Map<String, int>> kunci, // questionId -> label -> bobot
  required Map<String, Subtes> subtesSoal,
  required ExamConfig c,
}) {
  var twk = 0, tiu = 0, tkp = 0;
  for (final j in jawaban) {
    if (j.label == null) continue;             // kosong = 0
    final bobot = kunci[j.questionId]?[j.label] ?? 0;
    switch (subtesSoal[j.questionId]!) {
      case Subtes.twk: twk += bobot;
      case Subtes.tiu: tiu += bobot;
      case Subtes.tkp: tkp += bobot;
    }
  }
  final lulus = twk >= c.pgTwk && tiu >= c.pgTiu && tkp >= c.pgTkp;
  return ScoreResult(twk: twk, tiu: tiu, tkp: tkp, total: twk + tiu + tkp, lulusAmbang: lulus);
}
```

Untuk TWK dan TIU, bobot opsi benar adalah `poin_benar` (5) dan opsi lain 0, sehingga satu fungsi melayani ketiga subtes.

**Test vector wajib (Tahap 1):**

| Kasus | TWK | TIU | TKP | Total | Lulus ambang | Alasan |
|---|---|---|---|---|---|---|
| Semua kosong | 0 | 0 | 0 | 0 | tidak | |
| Tepat di batas | 65 | 80 | 166 | 311 | **ya** | 13 benar TWK, 16 benar TIU |
| Satu poin kurang di TKP | 65 | 80 | 165 | 310 | tidak | TKP di bawah 166 |
| Total tinggi, TWK kurang | 60 | 175 | 225 | 460 | tidak | 12 benar TWK = 60 < 65 |
| Semua sempurna | 150 | 175 | 225 | 550 | ya | |
| TKP semua bobot 3 | 65 | 80 | 135 | 280 | tidak | 45 x 3 = 135 |

---

## 9. Desain UI

### 9.1 Dasar pemikiran

Pengguna adalah calon ASN yang cemas dan sering belajar di ponsel pada malam hari. Dua hal paling dikenal peserta ujian di Indonesia: **lembar jawaban komputer (LJK)** dengan gelembung yang dihitamkan, dan **seragam dinas** berwarna biru tua dan khaki. Desain mengambil dua hal itu sebagai bahan, bukan hiasan.

Rencana awal sempat condong ke krem hangat dengan huruf serif dan aksen terakota, lalu ke latar gelap dengan satu aksen neon. Keduanya dibuang karena itu jawaban bawaan untuk "aplikasi belajar" dan tidak berasal dari subjek ini.

**Satu elemen yang dibuat berani:** gelembung jawaban bergaya LJK di layar ujian, dan **tiga batang ambang** di layar hasil. Sisanya sengaja tenang.

### 9.2 Design tokens

| Token | Nilai | Dipakai untuk |
|---|---|---|
| `biruDinas` | `#1B3358` | Tombol utama, judul, gelembung terisi |
| `kertas` | `#F3F5F2` | Latar layar (putih kehijauan dingin, bukan krem) |
| `tinta` | `#1C2430` | Teks utama |
| `tintaPudar` | `#5B6670` | Teks sekunder (kontras minimal 4,5:1 di atas `kertas`) |
| `garis` | `#C9CFCB` | Garis struktur, belum dijawab |
| `terjawab` | `#2E7D5B` | Status terjawab, batang memenuhi ambang |
| `penanda` | `#E3B23C` | Status ragu-ragu (seperti stabilo) |
| `gugur` | `#B3392F` | Batang di bawah ambang, kesalahan |

**Tipografi:**

| Peran | Font | Ukuran / tinggi baris |
|---|---|---|
| UI, judul, tombol | Plus Jakarta Sans (dirancang di Indonesia), bobot 400, 500, 700 | 12, 14, 16, 20, 24, 32 |
| Teks soal dan pembahasan | Source Serif 4 | 17 / 1,6; lebar baris maksimal sekitar 65 karakter |
| Angka timer dan skor | Plus Jakarta Sans dengan `fontFeatures: tabularFigures` | sesuai konteks |

**Bentuk dan jarak:** satuan jarak 4. Radius **berbeda menurut peran**: gelembung jawaban lingkaran penuh, tombol 12, lembar bawah 20, kolom input 8. Tidak ada bayangan kecuali pada lembar bawah. Struktur dibentuk oleh garis 1,5 px berwarna `garis`, bukan kartu bertumpuk.

### 9.3 Layar ujian

```
+----------------------------------------+
| Simulasi SKD                 sisa 78:42|   timer: angka tabular; di bawah 10 menit
| TWK, soal 12 dari 110        [ grid ]  |   teks jadi `gugur` dan tebal, tanpa kedip
+----------------------------------------+
|                                        |
|  Warga sebuah desa berbeda pendapat    |   teks soal: serif, rata kiri
|  mengenai lokasi balai desa ...        |
|                                        |
|  ( )  A. Pertama, Ketuhanan ...        |   gelembung kosong = hanya garis
|  ( )  B. Kedua, Kemanusiaan ...        |
|  ( )  C. Ketiga, Persatuan ...         |
|  (#)  D. Keempat, Kerakyatan ...       |   dipilih = terisi penuh `biruDinas`
|  ( )  E. Kelima, Keadilan ...          |
|                                        |
+----------------------------------------+
| [Tandai ragu]      [Sebelumnya] [Lanjut]|
+----------------------------------------+
```

- Grid nomor terbuka sebagai lembar bawah: petak 5 kolom; terjawab = terisi `terjawab`, ragu = bingkai `penanda`, belum = garis `garis`. Status ragu juga diberi ikon, supaya tidak hanya bergantung warna.
- Area sentuh opsi minimal 48 dp dan seluruh baris opsi bisa disentuh.
- Tidak ada animasi dekoratif. Sentuhan pada opsi memberi umpan balik langsung (isi gelembung), karena itu menjawab aksi pengguna.

### 9.4 Layar hasil: tiga batang ambang

```
Hasil Simulasi SKD 3                      Total 360 dari 550
Satu subtes di bawah batas.

TWK  [==========|=======      ]  60 dari 150
                ^ batas 65         kurang 5 poin, setara 1 soal

TIU  [===============|=====   ]  100 dari 175
                     ^ batas 80   di atas batas 20 poin

TKP  [========================|]  200 dari 225
                ^ batas 166       di atas batas 34 poin
```

- Panjang batang proporsional terhadap nilai maksimal; garis tegak menandai ambang. Batang berwarna `terjawab` bila memenuhi, `gugur` bila tidak.
- Kalimat ringkasan di atas ditulis berdasarkan data ("Satu subtes di bawah batas", "Semua subtes memenuhi batas"), bukan ucapan motivasi.
- Satu-satunya gerak non-interaktif di seluruh aplikasi: batang terisi sekali saat layar hasil dibuka. Hormati pengaturan *reduce motion* sistem.
- Di bawah batang: tombol **Lihat pembahasan** dan **Latih topik terlemah**.

### 9.5 Yang sengaja dihindari

- Gradasi sebagai hiasan, kartu identik bertumpuk, satu bayangan abu-abu di mana-mana.
- Label huruf kapital berjarak di atas setiap judul; penomoran "01 / 02 / 03" pada hal yang bukan urutan.
- Menonjolkan satu kata dalam judul dengan warna atau huruf miring.
- Tanda panah (→) di akhir tombol; animasi masuk geser-naik di tiap bagian; efek hover di semua kartu.
- Ilustrasi maskot atau emoji di layar ujian.

### 9.6 Aturan teks antarmuka

Kalimat sentence case, kata kerja aktif, satu nama untuk satu aksi di seluruh alur (tombol "Kumpulkan jawaban" menghasilkan pesan "Jawaban terkumpul"). Pesan kesalahan menyebut apa yang terjadi dan apa yang bisa dilakukan, tanpa meminta maaf berlebihan.

| Situasi | Teks |
|---|---|
| Tombol mulai | Mulai try out |
| Tombol akhir | Kumpulkan jawaban |
| Dialog kumpul | Masih ada 7 soal kosong dan 3 soal ditandai ragu. Kumpulkan sekarang? |
| Gagal kirim saat ujian | Jawaban belum terkirim ke server. Jawabanmu aman di perangkat ini, dan akan dikirim ulang otomatis. |
| Waktu habis | Waktu habis. Jawabanmu sudah dikumpulkan. |
| Riwayat kosong | Belum ada riwayat. Kerjakan try out pertama untuk melihat skormu di sini. |
| Paket terkunci | Paket ini untuk pengguna berbayar. Buka paket untuk mulai mengerjakan. |
| Pernyataan hasil | Memenuhi ambang batas try out ini. Ini bukan jaminan lolos seleksi. |

### 9.7 Kualitas dasar

Kontras teks minimal 4,5:1; area sentuh minimal 48 dp; mendukung ukuran teks sistem hingga 200%; fokus terlihat untuk keyboard dan pembaca layar (semantik pada gelembung jawaban: "Opsi A, belum dipilih"); mendukung mode gelap dengan token turunan yang diuji kontrasnya; layar kecil 360 dp dan tablet.

---

## 10. Struktur proyek

```
ambang/
  app/                       # aplikasi mobile
    lib/
      features/
        auth/ catalog/ exam/ result/ review/ analytics/ payment/ profile/
          data/  domain/  presentation/
      core/  (router, di, l10n, network)
  admin/                     # panel admin Flutter Web
  packages/
    core/                    # model freezed, skoring, ExamConfig, tema, tokens
      lib/theme/tokens.dart
      lib/scoring/hitung_skor.dart
  supabase/
    migrations/  functions/  seed/soal_seed.json
  docs/
    PRD.md  ASSUMPTIONS.md  CONTENT_GUIDE.md
```

Aturan: logika skoring ada di `packages/core` agar bisa diuji unit dan dipakai ulang di fungsi server; fitur tidak saling mengimpor presentasi.

---

## 11. Kebutuhan non-fungsional

| ID | Kebutuhan |
|---|---|
| NF-01 | Muat 110 soal pertama kali kurang dari 3 detik di 4G; pindah soal kurang dari 300 ms. |
| NF-02 | Tidak ada kehilangan jawaban pada crash, matikan paksa, atau putus koneksi. |
| NF-03 | Mampu 1.000 sesi serentak pada rilis, 5.000 pada Tahap 6. |
| NF-04 | TLS di semua lalu lintas; token dengan masa berlaku pendek dan refresh; RLS aktif di semua tabel. |
| NF-05 | Kunci jawaban tidak pernah ada di respons API, log klien, atau cache. |
| NF-06 | Android 8 ke atas dan iOS 14 ke atas. Ukuran unduhan awal di bawah 50 MB. |
| NF-07 | Kepatuhan UU Pelindungan Data Pribadi: persetujuan, hak hapus, minimisasi data. |
| NF-08 | Cakupan test unit di `packages/core` minimal 90%; alur ujian punya test integrasi. |

---

## 12. Konten soal

### 12.1 Prinsip

- **Soal asli CAT BKN tidak dirilis ke publik.** Soal yang beredar adalah ingatan peserta atau salinan bimbel dan berisiko hak cipta serta salah kunci. Aplikasi ini **meniru format dan tingkat kesulitan, bukan menyalin isi.**
- Sumber utama soal adalah **penulis manusia yang menguasai materi**. AI hanya boleh membantu membuat variasi atau draf pembahasan, dan setiap soal tetap melewati peninjau manusia.
- Rujukan topik: kisi-kisi resmi KemenPANRB/BKN.

### 12.2 Format soal

Semua soal pilihan ganda **5 opsi (A sampai E)**.

| Subtes | Penilaian | Ciri |
|---|---|---|
| TWK | 1 jawaban benar (5), lainnya 0 | Pengetahuan dan penerapan: pilar negara, nasionalisme, integritas, bela negara, bahasa Indonesia |
| TIU | 1 jawaban benar (5), lainnya 0 | Verbal, numerik, logika dan analitis, figural (soal gambar) |
| TKP | Lima opsi bernilai 1 sampai 5, tanpa duplikat | Situasi kerja; semua opsi masuk akal, tetapi mutunya berbeda. Pilar penilaian: pelayanan publik, jejaring kerja, sosial budaya, TIK, profesionalisme, anti-radikalisme |

**Format impor (JSON, satu objek per soal):**

```json
{
  "id": "tiu-0007",
  "subtes": "TIU",
  "topik": "numerik.aritmetika",
  "level": "sedang",
  "stem": "Harga sebuah baju Rp200.000 ...",
  "options": [
    {"label": "A", "teks": "Rp120.000", "bobot": 0},
    {"label": "B", "teks": "Rp130.000", "bobot": 0},
    {"label": "C", "teks": "Rp135.000", "bobot": 5},
    {"label": "D", "teks": "Rp140.000", "bobot": 0},
    {"label": "E", "teks": "Rp150.000", "bobot": 0}
  ],
  "penjelasan": "...",
  "sumber": "original",
  "status": "review"
}
```

Aturan validasi impor: tepat 5 opsi berlabel A sampai E; TWK/TIU tepat satu opsi bernilai 5 dan sisanya 0; TKP kelima bobot adalah 1, 2, 3, 4, 5 tanpa duplikat; `penjelasan` wajib terisi; `topik` harus ada di daftar topik.

### 12.3 Blueprint simulasi (default, sesuaikan dengan kisi-kisi resmi)

| Subtes | Jumlah | Sebaran topik |
|---|---|---|
| TWK | 30 | Pilar negara 8, nasionalisme 6, integritas 6, bela negara 6, bahasa Indonesia 4 |
| TIU | 35 | Verbal 9, numerik 13, logika dan analitis 8, figural 5 |
| TKP | 45 | Pelayanan publik 8, profesionalisme 8, anti-radikalisme 8, jejaring kerja 7, sosial budaya 7, TIK 7 |

Sebaran tingkat kesulitan per paket: 30% mudah, 50% sedang, 20% sulit.

### 12.4 Pengendalian kualitas

1. **Dua orang**: penulis dan peninjau berbeda. Peninjau mengerjakan soal tanpa melihat kunci, lalu membandingkan.
2. **Daftar periksa soal:** hanya satu jawaban benar yang bisa dipertahankan; tidak ada petunjuk bahasa (misalnya opsi benar selalu paling panjang); distraktor masuk akal; fakta konstitusi dan hukum dirujuk ke teks resmi; hitungan diverifikasi ulang.
3. **Uji coba:** 20 orang mengerjakan sebelum soal diterbitkan massal.
4. **Setelah rilis (analisis butir):** tingkat kesulitan (proporsi benar) idealnya 0,3 sampai 0,8; daya beda positif; soal yang sering dilaporkan atau punya daya beda negatif ditinjau ulang atau dipensiunkan.
5. **Bank awal:** 500 sampai 1.000 soal sebelum rilis publik (cukup untuk 5 sampai 8 paket tanpa banyak pengulangan).

### 12.5 Bank soal awal

Lampiran A berisi **24 soal orisinal** (8 TWK, 10 TIU, 6 TKP) sebagai standar mutu dan data seed Tahap 0. Seluruh jawaban dan hitungan telah diperiksa ulang. Soal figural tidak disertakan karena butuh aset gambar; tim konten membuatnya dengan format yang sama dan `stem_media`.

---

## 13. Risiko dan pertanyaan terbuka

| Risiko | Mitigasi |
|---|---|
| Salah kunci atau soal ambigu merusak kepercayaan | Peninjauan dua orang, fitur lapor soal, analisis butir |
| Aturan ambang batas berubah | Konfigurasi, bukan kode; verifikasi tiap periode |
| Pelanggaran hak cipta | Soal orisinal; larang impor soal salinan |
| Lonjakan peserta menjelang ujian | Skala otomatis, antrean kumpul jawaban, uji beban Tahap 5 |
| Penolakan toko aplikasi | Ikuti kebijakan pembelian konten digital sejak Tahap 4 |

**Pertanyaan yang perlu Anda putuskan:**

1. Apakah Supabase sebagai backend dapat diterima (Bagian 3), atau memakai Firebase / API sendiri?
2. Siapa penulis dan peninjau soal, dan berapa kapasitas produksinya per minggu?
3. Apakah nama kerja "Ambang" dipakai?
4. Apakah SKB masuk rencana tahun pertama?
5. Harga dan model berlangganan?


---

## Lampiran A. Bank soal awal (24 soal orisinal)

Seluruh soal ditulis orisinal dan bukan salinan soal CAT BKN. Data terstruktur ada di `soal_seed.json`.


### TWK (Tes Wawasan Kebangsaan), 8 soal


**twk-0001** (topik `pilar_negara.pancasila`, level sedang)

Warga sebuah desa berbeda pendapat mengenai lokasi pembangunan balai desa. Kepala desa mengundang perwakilan setiap dusun, mendengarkan seluruh usulan, lalu bersama-sama menyepakati lokasi yang manfaatnya paling luas. Sikap tersebut paling sesuai dengan pengamalan sila ke-...

- A. Pertama: Ketuhanan Yang Maha Esa
- B. Kedua: Kemanusiaan yang adil dan beradab
- C. Ketiga: Persatuan Indonesia
- D. Keempat: Kerakyatan yang dipimpin oleh hikmat kebijaksanaan dalam permusyawaratan/perwakilan **(kunci)**
- E. Kelima: Keadilan sosial bagi seluruh rakyat Indonesia

Pembahasan: Mengundang perwakilan, mendengarkan usulan, dan mengambil keputusan bersama melalui musyawarah adalah pengamalan sila keempat.


**twk-0002** (topik `pilar_negara.uud1945`, level mudah)

Undang-Undang Dasar Negara Republik Indonesia Tahun 1945 telah diubah (diamandemen) sebanyak...

- A. dua kali, pada 1999 dan 2000
- B. tiga kali, pada 1999 sampai 2001
- C. empat kali, pada 1999 sampai 2002 **(kunci)**
- D. empat kali, pada 2000 sampai 2003
- E. lima kali, pada 1999 sampai 2004

Pembahasan: Perubahan UUD 1945 dilakukan empat tahap oleh MPR: 1999, 2000, 2001, dan 2002.


**twk-0003** (topik `pilar_negara.uud1945`, level sedang)

Ketentuan bahwa "kedaulatan berada di tangan rakyat dan dilaksanakan menurut Undang-Undang Dasar" terdapat dalam...

- A. Pasal 1 ayat (2) UUD 1945 **(kunci)**
- B. Pasal 1 ayat (1) UUD 1945
- C. Pasal 1 ayat (3) UUD 1945
- D. Pasal 2 ayat (1) UUD 1945
- E. Pasal 3 ayat (1) UUD 1945

Pembahasan: Pasal 1 ayat (2) memuat kedaulatan rakyat. Ayat (1) mengatur bentuk negara kesatuan berbentuk republik, dan ayat (3) menyatakan Indonesia adalah negara hukum.


**twk-0004** (topik `bela_negara.dasar_hukum`, level sedang)

Seorang ASN mengikuti pelatihan dasar bela negara. Landasan konstitusional yang menegaskan hak dan kewajiban setiap warga negara untuk ikut serta dalam upaya pembelaan negara terdapat pada...

- A. Pasal 27 ayat (1) UUD 1945
- B. Pasal 28 UUD 1945
- C. Pasal 29 ayat (2) UUD 1945
- D. Pasal 31 ayat (1) UUD 1945
- E. Pasal 27 ayat (3) UUD 1945 **(kunci)**

Pembahasan: Pasal 27 ayat (3) menyatakan setiap warga negara berhak dan wajib ikut serta dalam upaya pembelaan negara. Ayat (1) mengatur persamaan kedudukan dalam hukum dan pemerintahan, Pasal 29 tentang agama, dan Pasal 31 tentang pendidikan.


**twk-0005** (topik `pilar_negara.bhinneka_tunggal_ika`, level mudah)

Semboyan "Bhinneka Tunggal Ika" yang tercantum pada lambang negara Garuda Pancasila diambil dari kitab...

- A. Negarakertagama karya Mpu Prapanca
- B. Sutasoma karya Mpu Tantular **(kunci)**
- C. Pararaton
- D. Arjunawiwaha karya Mpu Kanwa
- E. Bharatayuddha karya Mpu Sedah dan Mpu Panuluh

Pembahasan: Frasa tersebut berasal dari kakawin Sutasoma karya Mpu Tantular pada masa Majapahit. Semboyan ini diatur dalam Pasal 36A UUD 1945 sebagai bagian dari lambang negara.


**twk-0006** (topik `nasionalisme.sejarah_kemerdekaan`, level sedang)

Pada 18 Agustus 1945, lembaga yang mengesahkan UUD 1945 sebagai konstitusi pertama dan memilih Soekarno serta Mohammad Hatta sebagai presiden dan wakil presiden adalah...

- A. Panitia Persiapan Kemerdekaan Indonesia (PPKI) **(kunci)**
- B. Badan Penyelidik Usaha-usaha Persiapan Kemerdekaan Indonesia (BPUPKI)
- C. Komite Nasional Indonesia Pusat (KNIP)
- D. Panitia Sembilan
- E. Dewan Perwakilan Rakyat Sementara

Pembahasan: PPKI bersidang pada 18 Agustus 1945 dan mengesahkan UUD 1945. BPUPKI bertugas menyusun rancangan sebelumnya, dan Panitia Sembilan merumuskan Piagam Jakarta pada 22 Juni 1945.


**twk-0007** (topik `bahasa_indonesia.kata_baku`, level mudah)

Kelompok kata berikut yang seluruhnya merupakan kata baku adalah...

- A. apotik, risiko, analisis
- B. apotek, risiko, analisis **(kunci)**
- C. apotek, resiko, analisis
- D. apotek, risiko, analisa
- E. apotik, resiko, analisa

Pembahasan: Bentuk baku: apotek, risiko, analisis. Bentuk tidak baku: apotik, resiko, analisa.


**twk-0008** (topik `integritas.gratifikasi`, level sedang)

Seorang ASN di dinas perizinan menerima kiriman parsel bernilai besar dari pemohon sehari setelah izin pemohon terbit. Pemohon menyebutnya "ucapan terima kasih". Sikap yang paling sesuai dengan nilai integritas adalah...

- A. Menerimanya karena izin sudah terbit dan tidak ada permintaan sebelumnya
- B. Menerimanya, lalu membagikannya ke seluruh rekan agar tidak dianggap milik pribadi
- C. Menolaknya; bila sudah telanjur diterima, melaporkannya sebagai gratifikasi ke KPK atau unit pengendalian gratifikasi instansi dalam batas waktu yang ditentukan **(kunci)**
- D. Menyimpannya dulu dan mengembalikannya hanya jika ada yang mempermasalahkan
- E. Menerimanya asalkan dicatat dalam buku harian pribadi

Pembahasan: Pemberian yang berkaitan dengan jabatan dan layanan publik berpotensi gratifikasi. Penerima wajib menolak, atau melaporkan paling lambat 30 hari kerja sejak diterima. Pemberian setelah layanan selesai tetap berpotensi konflik kepentingan.


### TIU (Tes Intelegensia Umum), 10 soal


**tiu-0001** (topik `verbal.antonim`, level mudah)

Antonim kata KONKRET adalah...

- A. nyata
- B. padat
- C. pasti
- D. jelas
- E. abstrak **(kunci)**

Pembahasan: Konkret berarti nyata dan dapat diamati. Lawan katanya adalah abstrak.


**tiu-0002** (topik `verbal.analogi`, level mudah)

KOMPAS : ARAH = TERMOMETER : ...

- A. panas
- B. suhu **(kunci)**
- C. demam
- D. air raksa
- E. cuaca

Pembahasan: Kompas adalah alat untuk menunjukkan arah, termometer adalah alat untuk mengukur suhu. Hubungannya: alat dan besaran yang diukurnya.


**tiu-0003** (topik `logika.silogisme`, level sedang)

Premis 1: Semua pegawai yang lulus diklat mendapat sertifikat.  
Premis 2: Dodi tidak mendapat sertifikat.  
Kesimpulan yang pasti benar adalah...

- A. Dodi lulus diklat
- B. Dodi tidak ikut diklat
- C. Dodi pegawai yang kurang disiplin
- D. Dodi tidak lulus diklat **(kunci)**
- E. Semua pegawai yang mendapat sertifikat lulus diklat

Pembahasan: Bila lulus diklat maka mendapat sertifikat. Dodi tidak mendapat sertifikat, maka ia pasti tidak lulus diklat (modus tollens). Ia bisa saja ikut diklat tetapi tidak lulus, sehingga B belum tentu benar. E adalah kebalikan premis 1 dan tidak dapat disimpulkan.


**tiu-0004** (topik `logika.penalaran_urutan`, level sedang)

Lima orang mengantre di loket. Gita berada di depan Dian, Dian di depan Eko, Hana tepat di belakang Eko, dan Fani berada di belakang Hana. Siapa yang berada pada urutan ketiga dari depan?

- A. Gita
- B. Dian
- C. Eko **(kunci)**
- D. Hana
- E. Fani

Pembahasan: Urutan dari depan: Gita, Dian, Eko, Hana, Fani. Urutan ketiga adalah Eko.


**tiu-0005** (topik `logika.pola_huruf`, level sedang)

Lanjutkan pola berikut: B, D, G, K, P, ...

- A. U
- B. W
- C. X
- D. V **(kunci)**
- E. T

Pembahasan: Posisi huruf dalam alfabet: 2, 4, 7, 11, 16. Selisihnya +2, +3, +4, +5, sehingga selisih berikutnya +6: 16 + 6 = 22, yaitu huruf V.


**tiu-0006** (topik `numerik.deret`, level sedang)

Lanjutkan deret berikut: 2, 5, 11, 23, 47, ...

- A. 93
- B. 95 **(kunci)**
- C. 96
- D. 97
- E. 99

Pembahasan: Pola: kalikan 2 lalu tambah 1. 2→5, 5→11, 11→23, 23→47, maka 47 x 2 + 1 = 95.


**tiu-0007** (topik `numerik.aritmetika`, level sedang)

Harga sebuah baju Rp200.000. Toko memberi diskon 25%, lalu memberi diskon tambahan 10% dari harga setelah diskon pertama. Berapa harga akhir baju tersebut?

- A. Rp120.000
- B. Rp130.000
- C. Rp135.000 **(kunci)**
- D. Rp140.000
- E. Rp150.000

Pembahasan: Setelah diskon 25%: 200.000 x 0,75 = 150.000. Setelah diskon 10%: 150.000 x 0,9 = 135.000. Jawaban Rp130.000 muncul bila kedua diskon dijumlahkan menjadi 35%, yang keliru karena diskon kedua dihitung dari harga baru.


**tiu-0008** (topik `numerik.soal_cerita`, level sulit)

Andi bersepeda dari kota A ke kota B sejauh 60 km dengan kecepatan 20 km/jam. Pulangnya ia menempuh jalur yang sama dengan kecepatan 30 km/jam. Berapa kecepatan rata-rata Andi selama perjalanan pergi dan pulang?

- A. 24 km/jam **(kunci)**
- B. 25 km/jam
- C. 26 km/jam
- D. 27 km/jam
- E. 30 km/jam

Pembahasan: Waktu pergi 60 : 20 = 3 jam, waktu pulang 60 : 30 = 2 jam. Jarak total 120 km, waktu total 5 jam, sehingga kecepatan rata-rata 120 : 5 = 24 km/jam. Rata-rata hitung 25 km/jam adalah jebakan umum.


**tiu-0009** (topik `numerik.pekerjaan`, level sedang)

Rina dapat menyelesaikan satu pekerjaan sendirian dalam 12 hari, sedangkan Budi dalam 6 hari. Jika keduanya bekerja bersama, pekerjaan itu selesai dalam...

- A. 3 hari
- B. 4 hari **(kunci)**
- C. 5 hari
- D. 6 hari
- E. 9 hari

Pembahasan: Per hari Rina mengerjakan 1/12 dan Budi 1/6 = 2/12. Bersama: 3/12 = 1/4 pekerjaan per hari, sehingga selesai dalam 4 hari.


**tiu-0010** (topik `numerik.rata_rata`, level sedang)

Rata-rata nilai ujian 8 siswa adalah 72. Setelah seorang siswa baru bergabung dan nilainya dimasukkan, rata-rata menjadi 74. Berapa nilai siswa baru tersebut?

- A. 82
- B. 86
- C. 88
- D. 90 **(kunci)**
- E. 92

Pembahasan: Jumlah awal 8 x 72 = 576. Jumlah baru 9 x 74 = 666. Nilai siswa baru 666 - 576 = 90.


### TKP (Tes Karakteristik Pribadi), 6 soal


**tkp-0001** (topik `pelayanan_publik`, level sedang)

Anda petugas loket di kantor pelayanan. Seorang warga lanjut usia datang tanpa membawa salah satu berkas persyaratan, lalu mulai marah karena sudah lama menunggu. Antrean di belakangnya masih panjang. Tindakan Anda adalah...

- A. Menjelaskan bahwa aturan tidak bisa diubah dan meminta warga tidak marah-marah *(bobot 1)*
- B. Menenangkan warga, menjelaskan berkas yang kurang, dan membantu mencari cara tercepat melengkapinya, misalnya menunjukkan layanan daring atau tempat mencetak *(bobot 5)*
- C. Menyarankan warga datang di hari lain karena antrean sedang panjang *(bobot 2)*
- D. Menjelaskan berkas yang kurang lalu mempersilakan warga kembali setelah melengkapinya *(bobot 4)*
- E. Meminta rekan melayani warga tersebut sementara Anda melayani antrean berikutnya *(bobot 3)*

Pembahasan: Skor tertinggi pada pilihan yang tetap menghormati warga, menjelaskan persoalan, dan membantu mencari jalan keluar. Mengalihkan ke rekan tanpa penjelasan (3) atau meminta datang lain hari (2) tidak menyelesaikan kebutuhan warga. Menjawab dengan menegaskan aturan secara kaku (1) paling rendah.


**tkp-0002** (topik `profesionalisme`, level sedang)

Atasan meminta sebuah laporan selesai besok pagi, padahal Anda juga memiliki tugas lain dengan tenggat yang sama. Anda menyadari keduanya tidak mungkin selesai tepat waktu. Tindakan Anda adalah...

- A. Menyampaikan kondisi kepada atasan, menjelaskan tugas yang sedang dikerjakan, dan mengusulkan prioritas atau penyesuaian tenggat *(bobot 5)*
- B. Mengerjakan keduanya sampai larut malam tanpa memberi tahu siapa pun *(bobot 3)*
- C. Mengerjakan laporan atasan lebih dulu, lalu memberi tahu pemilik tugas lain bahwa pekerjaan akan terlambat *(bobot 4)*
- D. Mengerjakan tugas yang paling mudah lebih dulu dan menunggu atasan menanyakan perkembangan *(bobot 1)*
- E. Meminta rekan mengerjakan salah satu tugas tanpa memberi tahu atasan *(bobot 2)*

Pembahasan: Komunikasi dini dan usulan prioritas (5) adalah sikap profesional. Mendahulukan tugas atasan lalu memberi kabar (4) masih bertanggung jawab. Memaksakan diri tanpa melapor (3) berisiko pada mutu. Mengalihkan tugas tanpa izin (2) dan pasif (1) paling rendah.


**tkp-0003** (topik `anti_radikalisme`, level sedang)

Dalam grup WhatsApp kantor, seorang rekan sering mengirim pesan yang merendahkan suku dan agama tertentu, dan beberapa orang menanggapinya dengan tertawa. Tindakan Anda adalah...

- A. Diam saja karena bukan urusan Anda *(bobot 1)*
- B. Mengingatkan secara terbuka di grup agar pesan semacam itu dihentikan *(bobot 4)*
- C. Menegur rekan itu secara pribadi dengan santun, mengingatkan etika dan aturan ASN, dan melapor ke atasan bila berulang *(bobot 5)*
- D. Keluar dari grup agar tidak terlibat *(bobot 2)*
- E. Menyimpan bukti dan melapor ke atasan tanpa menegur lebih dulu *(bobot 3)*

Pembahasan: Teguran pribadi yang santun disertai eskalasi bila berulang (5) menjaga hubungan sekaligus menegakkan nilai. Teguran terbuka (4) efektif tetapi berisiko mempermalukan. Langsung melapor (3) melewati langkah pembinaan. Menghindar (2) dan membiarkan (1) tidak menyelesaikan masalah.


**tkp-0004** (topik `tik`, level sedang)

Anda menerima email yang mengaku dari bagian kepegawaian dan meminta Anda memperbarui kata sandi akun kantor melalui sebuah tautan. Alamat pengirimnya tampak janggal. Tindakan Anda adalah...

- A. Memperbarui kata sandi melalui tautan itu agar akun tidak diblokir *(bobot 1)*
- B. Membuka tautan, tetapi tidak memasukkan kata sandi *(bobot 2)*
- C. Tidak mengeklik tautan, lalu menghapus email tersebut *(bobot 3)*
- D. Memastikan keaslian email melalui saluran resmi bagian kepegawaian sebelum mengeklik apa pun *(bobot 4)*
- E. Tidak mengeklik tautan, melaporkan email ke tim TI, dan mengingatkan rekan agar waspada *(bobot 5)*

Pembahasan: Melaporkan ke tim TI dan memperingatkan rekan (5) mencegah korban lain. Memverifikasi lewat saluran resmi (4) aman tetapi tidak membantu pencegahan. Menghapus saja (3) menyelesaikan urusan sendiri. Membuka tautan (2) sudah berisiko, dan mengikuti tautan (1) paling berbahaya.


**tkp-0005** (topik `jejaring_kerja`, level sedang)

Anda ditugaskan dalam tim lintas unit. Salah satu anggota dari unit lain tidak responsif, dan bagian pekerjaannya menghambat seluruh tim. Tindakan Anda adalah...

- A. Menunggu sampai ia menyelesaikan bagiannya sendiri *(bobot 1)*
- B. Melapor langsung kepada atasan unitnya tanpa menghubunginya lebih dulu *(bobot 3)*
- C. Menghubunginya langsung untuk menanyakan kendala dan menawarkan bantuan, lalu membahasnya dengan ketua tim bila tetap terhambat *(bobot 5)*
- D. Mengambil alih bagiannya agar tugas tepat waktu tanpa memberi tahu siapa pun *(bobot 2)*
- E. Membahas keterlambatan dalam rapat tim agar disepakati jadwal baru *(bobot 4)*

Pembahasan: Menanyakan kendala dan menawarkan bantuan (5) menjaga hubungan kerja dan mencari akar masalah. Membahasnya di rapat tim (4) terbuka tetapi kurang personal. Melapor ke atasan unitnya (3) melompati komunikasi langsung. Mengambil alih diam-diam (2) dan menunggu (1) tidak menyelesaikan masalah.


**tkp-0006** (topik `profesionalisme.integritas`, level sulit)

Anda mengetahui kepala seksi Anda memakai kendaraan dinas untuk keperluan keluarga pada akhir pekan. Tindakan Anda adalah...

- A. Membiarkan saja karena atasan lebih berpengalaman *(bobot 1)*
- B. Menegur kepala seksi secara pribadi bahwa tindakan itu melanggar aturan *(bobot 4)*
- C. Memastikan fakta terlebih dahulu, lalu melaporkannya melalui saluran pengaduan resmi instansi *(bobot 5)*
- D. Mengunggah foto kendaraan tersebut ke media sosial *(bobot 2)*
- E. Menceritakannya kepada rekan-rekan agar menjadi perhatian bersama *(bobot 3)*

Pembahasan: Memverifikasi fakta lalu memakai saluran resmi (5) melindungi pelapor dan prosesnya sah. Menegur langsung (4) berani tetapi berisiko membuat atasan membela diri. Bergosip (3) tidak menyelesaikan masalah, mengunggah ke media sosial (2) melanggar etika dan prosedur, dan membiarkan (1) menyalahi integritas.
