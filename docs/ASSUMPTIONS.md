# Asumsi dan keputusan

Sesuai PRD Bagian 0 poin 4: hal yang tidak dijelaskan PRD dicatat di sini. **[perlu keputusan]** = butuh jawaban pemilik produk. Keputusan arsitektur besar ada di [ADR-001](ADR-001-lokal-penuh.md).

## Status verifikasi (penting)

**A-01.** Lingkungan tempat kode ini ditulis tidak punya Flutter/Dart SDK dan tidak punya akses jaringan. Artinya:
- **Belum pernah dijalankan:** `flutter analyze`, `flutter test`, `build_runner`, `gen-l10n`, dan aplikasinya. Kode Dart ditulis hati-hati dan lolos pemeriksaan statis sederhana (impor, kurung, kecocokan kolom Drift), tetapi kemungkinan masih ada galat kompilasi kecil.
- Versi paket di `pubspec.yaml` dipin dari pengetahuan penyusun dan belum diuji `pub get`. Bila konflik: `flutter pub upgrade --major-versions`.
- Nama berkas font di `tool/ambil_font.*` mengikuti repositori google/fonts dan belum dicoba diunduh. Bila 404, unduh dari fonts.google.com dan beri nama seperti di `packages/core/pubspec.yaml`.
- Alur setup yang disarankan: jalankan "Setup awal" (VS Code task), lalu kirimkan galat yang muncul bila ada.

## Teknis

**A-02 Model tanpa freezed.** `ExamConfig`, `Jawaban`, `ScoreResult` berupa kelas biasa. Baris database memakai kelas hasil Drift. `freezed` ditambahkan bila nanti benar-benar dibutuhkan.

**A-03 Riverpod tanpa generator.** Memakai `Notifier`/`AsyncNotifier` biasa (flutter_riverpod 2.x), bukan `riverpod_generator`, supaya satu-satunya langkah `build_runner` hanya untuk Drift. Bila Riverpod 3 dipakai, `valueOrNull` menjadi `value`.

**A-04 Font variabel.** Plus Jakarta Sans dan Source Serif 4 berupa font variabel; setiap gaya meneruskan `FontVariation.weight`.

**A-05 Palet (diganti).** Tampilan mengikuti gaya Duolingo atas permintaan pengguna: hijau cerah, api oranye, biru informasi, bentuk membulat. Warna Duolingo asli (#58CC02 hijau, #FF9600 oranye) tidak lolos kontras 4,5:1 di atas putih, jadi mode terang memakai hijau #3A8000 dan oranye #C96A00; warna asli dipakai di mode gelap. Nama token `biruDinas` menjadi `utama`. Nilai PRD 9.2 tidak lagi berlaku. Kontras diuji di `packages/core/test/tema_test.dart`.

**A-06 Garis komponen interaktif. [perlu keputusan]** `garis` (#C9CFCB) hanya 1,44:1 di atas `kertas`, di bawah 3:1 (WCAG 1.4.11). Gelembung kosong, petak "belum dijawab", dan kolom input memakai `tintaPudar` (5,35:1); `garis` hanya untuk pemisah.

**A-07 Kunci di perangkat.** Bobot disimpan di `question_options.bobot` (tidak ada tabel kunci terpisah karena tak ada batas klien-server). Lihat ADR-001 untuk konsekuensinya.

**A-08 Sesi tertutup saat dibuka kembali.** Tanpa server, kumpul otomatis berjalan ketika aplikasi dibuka (`kumpulkanKedaluwarsa`) dan memakai `expires_at` sebagai waktu kumpul. Jam tidak boleh mundur (`JamAman`); batasannya ada di komentar kelasnya.

**A-09 Status soal.** Soal dari aset diberi status `published` saat dimuat (`AppConfig.terbitkanSeed`). Impor admin masuk sebagai `review` atau `draft` dan harus diubah ke `terbit` lewat tab Bank soal sebelum bisa masuk paket. Aturan penulis berbeda dari penerbit (T-204) tidak ditegakkan pada mode satu perangkat.

**A-10 Paket.** (Diperbarui: paket tetap `paket_mini` diarsipkan; katalog kini berisi paket acak, lihat A-30.) `latihan_mini` (24 soal contoh) adalah profil aturan buatan: ambangnya dikecilkan proporsional (20/25/23) hanya agar bisa berlatih. **Bukan ambang SKD.** Simulasi penuh 110 soal baru bisa dirakit setelah bank punya minimal 30 TWK, 35 TIU, 45 TKP berstatus terbit.

**A-11 Blueprint (tidak dikerjakan, dikeluarkan dari lingkup).** Perakit menyebar soal merata antar kelompok topik. Blueprint ketat 12.3 dan sebaran kesulitan 30/50/20 tidak akan dibuat.

**A-12 Urutan opsi tidak diacak.** F-312 hanya mengacak urutan soal dalam subtes. Pembahasan merujuk huruf opsi ("B belum tentu benar"), sehingga mengacak opsi akan merusaknya.

**A-13 Admin di dalam aplikasi.** Menu admin tampil di mode debug, atau di rilis hanya untuk email dalam `--dart-define=ADMIN_EMAILS=...`. Ini penjagaan antarmuka, bukan keamanan: siapa pun yang memegang perangkat tetap dapat mengubah databasenya. Editor soal per butir (T-202) belum ada; soal ditambah lewat impor JSON.

**A-14 Akun tamu (diubah).** Tombol *Masuk sebagai tamu* selalu tersedia, juga saat Firebase aktif, supaya teman bisa mencoba tanpa akun Google. Data tamu memakai `uid = "tamu"`, tersimpan di perangkat, dan tidak ikut pulih bila aplikasi dihapus. Sesi tamu tidak diingat setelah aplikasi ditutup (ketuk lagi). Semua tamu di satu perangkat berbagi data yang sama.

**A-15 Ganti akun di satu perangkat.** Data lokal dipisah per `uid`; dua akun Google di satu ponsel tidak melihat riwayat satu sama lain, tetapi berbagi bank soal.

## Tahap 3 (statistik)

**A-16 Definisi akurasi.** Akurasi topik = skor / skor maksimum seluruh soal topik itu yang pernah muncul di sesi yang sudah dikumpulkan; soal kosong dihitung 0 (konsisten dengan skor asli). Untuk TKP, ini rasio poin terhadap 5 per soal, bukan "benar/salah".
**A-17 Topik terlemah.** Akurasi terendah di antara topik yang muncul minimal 2 kali (seri: soal terbanyak, lalu nama). Bila belum ada, tombol di layar hasil memakai ambang 1 soal. Angka 2 dan 3 topik adalah pilihan penyusun, **[perlu keputusan]**.
**A-18 Paket latihan topik.** Id `latihan.<topik>`, status `latihan` (tidak tampil di katalog, tetap tampil di riwayat), maksimal 15 soal terbit, durasi proporsional dari profil aturan pertama. Disusun ulang tiap dipanggil kecuali ada sesi berjalan. Memakai profil aturan pertama di tabel, jadi bila ada beberapa profil, durasinya mengikuti urutan tabel.
**A-19 Tren.** 20 sesi terakhir, akurasi per sesi (semua jenis paket digabung, termasuk latihan). Sesi yang soalnya sudah dihapus dari bank dilewati soal itu saja.
**A-20 Perilaku latihan.** Sesi latihan topik masuk statistik seperti sesi lain, sehingga berlatih pada topik lemah mengangkat akurasinya.

## Tahap 2 (konten dan admin)

**A-21 Impor CSV.** Teks yang tidak diawali `[` atau `{` dianggap CSV. Pemisah koma atau titik koma (Excel Indonesia) terdeteksi dari baris judul; huruf besar/kecil `subtes` dan `level` dinormalkan. Hasil CSV melewati validasi dan impor atomik yang sama dengan JSON.
**A-22 Laporan soal.** Tabel `soal_reports` (skema versi 2, migrasi `createTable`). Satu laporan terbuka per pengguna per soal; laporan tersimpan lokal di perangkat pelapor, jadi antrean admin hanya berisi laporan dari perangkat yang sama. Antrean lintas pengguna baru bermakna jika ada server (di luar ADR-001).
**A-23 Editor per butir.** `Admin > Bank soal`: tombol *Soal baru* dan ikon pensil. Validasi sama dengan impor (`validasiSoal`), subtes soal lama tidak bisa diubah (id memuat subtes), id baru = nomor tertinggi + 1. Editor boleh menetapkan status apa pun, termasuk terbit. Soal dari aset `soal_seed.json` yang diedit akan tertimpa lagi bila isi berkas aset berubah (hash baru) atau saat *muat ulang soal contoh*.
**A-24 Dikeluarkan dari lingkup.** Unggah gambar, teks kaya, dan tampilan gambar/tabel/rumus pada soal (F-311) tidak akan dibuat; soal berupa teks. Kolom `stem_media` tetap ada di database tetapi tidak dipakai. Soal figural tidak didukung. Aturan penulis berbeda dari penerbit (T-204) tidak bermakna di satu perangkat.

## Tambahan di luar PRD

**A-25 Cadangan riwayat.** Tab Profil > *Cadangkan* menyimpan berkas JSON (sesi, jawaban, skor, paket terkait); *Pulihkan riwayat* memasukkannya kembali dan tidak menimpa data yang ada. Bank soal tidak ikut: di perangkat baru, muat dulu soal (seed/impor) dengan id yang sama, kalau tidak sesi terkait dilewati. Sesi berjalan tidak dipindahkan. Berkas tidak dienkripsi dan boleh dipulihkan ke akun lain.

**A-26 Profil dan kebiasaan.** Profil (nama, formasi, tanggal ujian, target harian) disimpan di `app_meta` per uid, tanpa tabel baru. Hitung mundur dihitung dari tanggal kalender lokal. Nama dan formasi hanya tampil di layar Profil (tidak dikirim ke mana pun).
**A-27 Streak dan target.** Hari dianggap aktif bila ada minimal satu jawaban (soal ujian atau soal harian) pada tanggal lokal itu. Streak tidak putus sampai hari ini berakhir. Target harian = jumlah soal dijawab hari ini (ujian + soal harian), default 10. Perpindahan zona waktu bisa menggeser batas hari.
**A-28 Soal harian.** Satu soal terbit per pengguna per hari, dipilih deterministik (hash uid + tanggal). Hanya jawaban pertama yang dihitung; hasilnya tidak masuk skor atau statistik topik. **[perlu keputusan]** apakah soal harian perlu masuk statistik.
**A-29 Pengingat belajar (F-602) kembali masuk lingkup atas permintaan pengguna.** Notifikasi lokal (tanpa server), bawaan aktif pukul 19.00, diatur di Profil. 7 hari ke depan dijadwalkan sekaligus dan disusun ulang tiap aplikasi dibuka atau soal dijawab; hari yang sudah ada jawabannya dilewati. Jadwal memakai alarm tidak tepat waktu (bisa bergeser beberapa menit) agar tidak butuh izin alarm tepat. Bila aplikasi tidak dibuka lebih dari 7 hari, pengingat berhenti sendiri. Izin notifikasi diminta saat pertama (Android 13+); jika ditolak, tidak ada notifikasi. Beberapa HP (Xiaomi, Oppo, Vivo) mematikan notifikasi aplikasi di latar; pengguna perlu mengizinkan *autostart*/tanpa pembatasan baterai.

## Tahap 3 (bank besar, paket acak, tampilan baru)

**A-30 Paket acak.** Paket `acak.*` (simulasi 30/35/45, TWK 30, TIU 35, TKP 45, dan Latihan cepat 3/3/4 yang tersembunyi dari katalog) tidak punya baris `package_questions`. Soal dipilih saat sesi dimulai dari semua soal berstatus terbit: tiap subtes diambil bergiliran antar kelompok topik, soal yang belum pernah dijawab pengguna itu didahulukan, lalu urutan diacak. Hasilnya berbeda untuk tiap pengguna dan tiap sesi, dan disimpan di `attempts.urutan` sehingga sesi yang dibuka ulang tetap sama. Opsi A sampai E tidak diacak karena pembahasan menyebut hurufnya. Durasi paket parsial proporsional.
**A-31 Bank soal bawaan.** `soal_seed.json` kini 978 soal: TWK 480 dan TKP 309 dari berkas pengguna, TIU 189 (10 awal + 179 dibuat program, kunci dihitung kode). Semua berstatus review di berkas dan dipaksa terbit saat muat (`AppConfig.terbitkanSeed`). **Belum ada yang ditinjau manusia.** Soal TIU buatan program berpola template.
**A-32 Streak.** Api menyala bila hari ini ada minimal satu jawaban (ujian, latihan, latihan cepat, atau soal harian). Kartu api di beranda menampilkan pekan ini (Senin sampai Minggu), target harian, rekor terpanjang, dan total hari aktif; ketuk kartu atau lencana api untuk penjelasan. Hari aktif dihitung dari 400 hari terakhir.
**A-33 Konfirmasi.** Dialog konfirmasi untuk: keluar akun, pulihkan cadangan, hapus tanggal ujian, keluar dari ujian, kumpulkan jawaban, muat ulang soal contoh, ubah status soal, tandai laporan selesai. Tidak dikonfirmasi: simpan profil (bisa diubah lagi), impor dan rakit paket admin.
**A-34 Navigasi.** Tiga tab bawah: Beranda, Statistik, Profil. Cadangan, pulihkan, riwayat, admin, dan keluar berpindah ke tab Profil.

## Belum dikerjakan dari Tahap 1

| Item | Alasan |
|---|---|
| F-105 hapus akun | Tahap 5; data lokal terhapus saat aplikasi dihapus |
| F-307 sinkron server | Tidak berlaku (ADR-001) |

## Catatan konten

**K-01 Petunjuk bahasa.** PRD 12.4 melarang opsi benar yang selalu terpanjang. Di seed, kunci adalah satu-satunya opsi terpanjang pada `twk-0001`, `twk-0008`, `tiu-0001`. Awasi saat bank bertambah.
**K-02 Kunci TKP terpanjang.** Pada soal TKP tambahan, opsi dengan bobot 5 adalah opsi terpanjang di 298 dari 309 butir. Ini melanggar PRD 12.4 dan membuat soal bisa ditebak dari panjang jawaban. Perlu disunting sebelum dipakai sebagai ukuran kemampuan.
**K-03 TWK tambahan.** Tidak ada soal level `sulit`; penjelasan TKP bersifat umum; banyak butir mirip. Tinjau sampel sebelum dipakai serius.
