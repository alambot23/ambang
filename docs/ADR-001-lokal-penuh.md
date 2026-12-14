# ADR-001: Soal, jawaban, dan skor disimpan lokal (Drift)

Tanggal: 6 Desember 2026. Status: diputuskan pemilik produk.

## Keputusan

- Bank soal, sesi, jawaban, dan skor ada di **Drift (SQLite) di perangkat**. Tidak ada request jaringan untuk ujian.
- `hitungSkor` (`packages/core`) dipanggil langsung di aplikasi.
- Soal awal dimuat dari `app/assets/soal_seed.json`; soal tambahan lewat **seeder admin** di dalam aplikasi (impor JSON).
- Login Google tetap lewat **Firebase Auth**. Firebase hanya untuk identitas; `uid` dipakai sebagai pemilik data lokal.
- Supabase (skema, RLS, RPC, job auto-submit) **dihapus dari rencana**. Isi tahap 0 versi Supabase ada di `ambang-tahap0.zip`.

## Dampak pada aturan PRD Bagian 0

| Aturan | Status | Catatan |
|---|---|---|
| R1 kunci tidak dikirim ke klien | **Tidak berlaku** | Kunci ada di SQLite perangkat; pengguna yang memodifikasi perangkat bisa membacanya. Dapat diterima untuk try out pribadi, **tidak** untuk kompetisi atau leaderboard. |
| R2 skoring hanya di server | **Diganti** | Skoring di perangkat lewat satu fungsi yang diuji (`hitungSkor`). Skor lokal bisa dipalsukan oleh pemilik perangkat. |
| R3 aturan dari `exam_config` | Berlaku | Tabel `exam_configs` lokal, diisi dari `assets/exam_config.json`. |
| R4 timer dari `expires_at` | Berlaku, dengan penyesuaian | `expires_at` disimpan lokal. Jam tidak boleh mundur: `JamAman` memakai maksimum dari jam sistem dan waktu terakhir terlihat. |
| R5 simpan lokal dulu | Berlaku | Setiap jawaban langsung ditulis ke SQLite. |
| R6, R7 | Berlaku | |

## Konsekuensi yang perlu diketahui

- **Auto-submit saat aplikasi tertutup** tidak mungkin tanpa server. Sesi yang lewat `expires_at` dikumpulkan otomatis saat aplikasi dibuka berikutnya, dengan waktu kumpul = `expires_at`.
- **Data tidak berpindah antar perangkat.** Ganti ponsel = riwayat hilang, kecuali nanti ditambah ekspor atau cadangan.
- **Tahap 4 (pembayaran) dan leaderboard** butuh server. Ditunda sampai ada keputusan baru. Persentil dikeluarkan dari lingkup.
- **Pembaruan soal** lewat rilis aplikasi (aset) atau impor admin per perangkat.
