# Panduan konten soal

Ringkasan kerja untuk penulis dan peninjau. Rujukan lengkap: PRD Bagian 12.

## Prinsip

- Soal **orisinal**. Jangan menyalin soal CAT BKN, ingatan peserta, atau bimbel.
- AI hanya membantu variasi atau draf pembahasan. Setiap soal tetap ditinjau manusia.
- Topik mengikuti kisi-kisi resmi KemenPANRB/BKN.

## Format

Satu objek JSON per soal, lima opsi A sampai E. Contoh lengkap: `app/assets/soal_seed.json`.

| Subtes | Bobot opsi |
|---|---|
| TWK, TIU | tepat satu opsi bernilai 5, empat lainnya 0 |
| TKP | 1, 2, 3, 4, 5, masing-masing tepat sekali |

Ditolak otomatis saat impor: opsi bukan 5 atau label bukan A sampai E; bobot tidak sesuai tabel; `stem`, `penjelasan`, atau teks opsi kosong; `topik` tidak terdaftar atau milik subtes lain; `id` tidak berformat `twk-0001` / `tiu-0001` / `tkp-0001` atau awalannya tidak sesuai subtes; `status` selain `draft` atau `review`.

Impor bersifat semua atau tidak sama sekali dan melaporkan setiap baris bermasalah.

**Pembahasan merujuk huruf opsi** ("B belum tentu benar"), jadi urutan opsi tidak diacak oleh aplikasi dan tidak boleh diubah setelah pembahasan ditulis.

## Daftar periksa peninjau

1. Kerjakan soal **tanpa melihat kunci**, lalu bandingkan.
2. Hanya satu jawaban benar yang bisa dipertahankan.
3. Tidak ada petunjuk bahasa (opsi benar tidak selalu paling panjang).
4. Distraktor masuk akal.
5. Fakta konstitusi dan hukum dicek ke teks resmi; hitungan dihitung ulang.
6. Penulis dan peninjau adalah orang berbeda.

## Alur di aplikasi

1. Tulis JSON, impor lewat *Admin soal > Impor* (masuk berstatus ditinjau).
2. Peninjau memeriksa di tab *Bank soal*, lalu mengubah status ke **terbit**.
3. Rakit paket di tab *Paket*.

Untuk soal yang ikut rilis aplikasi, tambahkan ke `app/assets/soal_seed.json` (otomatis terbit saat dimuat).
