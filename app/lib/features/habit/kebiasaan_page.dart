import 'dart:convert';
import 'dart:typed_data';

import 'package:ambang_core/ambang_core.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/gen/app_localizations.dart';
import '../../core/notif/pengingat.dart';
import '../../core/providers.dart';
import '../../core/ui/konfirmasi.dart';
import '../catalog/beranda_page.dart';
import '../exam/gelembung_opsi.dart';
import 'kebiasaan_repository.dart';

final kebiasaanRepositoryProvider =
    Provider((ref) => KebiasaanRepository(ref.watch(databaseProvider)));

final ringkasanProvider = FutureProvider.autoDispose<RingkasanKebiasaan?>((ref) async {
  final uid = ref.watch(uidProvider);
  if (uid == null) return null;
  return ref.watch(kebiasaanRepositoryProvider).ringkasan(uid);
});

// ---------------------------------------------------------------------------
// Profil (tab ketiga)
// ---------------------------------------------------------------------------

class ProfilPage extends ConsumerStatefulWidget {
  const ProfilPage({super.key});

  @override
  ConsumerState<ProfilPage> createState() => _ProfilPageState();
}

class _ProfilPageState extends ConsumerState<ProfilPage> {
  final _nama = TextEditingController();
  final _formasi = TextEditingController();
  final _target = TextEditingController(text: '10');
  DateTime? _tanggal;
  PengaturanPengingat _pengingat = const PengaturanPengingat();
  bool _siap = false;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    final uid = ref.read(uidProvider);
    if (uid != null) {
      final p = await ref.read(kebiasaanRepositoryProvider).profil(uid);
      _nama.text = p.nama;
      _formasi.text = p.formasi;
      _target.text = '${p.targetHarian}';
      _tanggal = p.tanggalUjian;
      _pengingat = await ref.read(kebiasaanRepositoryProvider).pengingat(uid);
    }
    if (mounted) setState(() => _siap = true);
  }

  @override
  void dispose() {
    _nama.dispose();
    _formasi.dispose();
    _target.dispose();
    super.dispose();
  }

  void _info(String teks) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));
  }

  Future<void> _pilihTanggal() async {
    final sekarang = DateTime.now();
    final t = await showDatePicker(
      context: context,
      initialDate: _tanggal ?? sekarang,
      firstDate: DateTime(sekarang.year - 1),
      lastDate: DateTime(sekarang.year + 3),
    );
    if (t != null) setState(() => _tanggal = t);
  }

  Future<void> _hapusTanggal() async {
    final l10n = AppLocalizations.of(context);
    final ya = await konfirmasi(
      context,
      judul: l10n.konfirmasiHapusTanggalJudul,
      isi: l10n.konfirmasiHapusTanggalIsi,
      aksi: l10n.tombolYaHapus,
      bahaya: true,
    );
    if (ya && mounted) setState(() => _tanggal = null);
  }

  Future<void> _ubahPengingat(PengaturanPengingat baru) async {
    final uid = ref.read(uidProvider);
    if (uid == null) return;
    setState(() => _pengingat = baru);
    await ref.read(kebiasaanRepositoryProvider).simpanPengingat(uid, baru);
    ref.invalidate(ringkasanProvider); // shell menyusun ulang jadwal notifikasi
  }

  Future<void> _pilihJam() async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _pengingat.jam, minute: _pengingat.menit),
    );
    if (t != null) await _ubahPengingat(_pengingat.salin(jam: t.hour, menit: t.minute));
  }

  Future<void> _simpan() async {
    final uid = ref.read(uidProvider);
    if (uid == null) return;
    await ref.read(kebiasaanRepositoryProvider).simpanProfil(
          uid,
          ProfilPengguna(
            nama: _nama.text,
            formasi: _formasi.text,
            tanggalUjian: _tanggal,
            targetHarian: int.tryParse(_target.text) ?? 10,
          ),
        );
    ref.invalidate(ringkasanProvider);
    _info(AppLocalizations.of(context).profilTersimpan);
  }

  Future<void> _cadangkan() async {
    final l10n = AppLocalizations.of(context);
    final uid = ref.read(uidProvider);
    if (uid == null) return;
    final teks = await ref.read(cadanganRepositoryProvider).ekspor(uid);
    final tgl = DateTime.now().toIso8601String().substring(0, 10);
    final jalur = await FilePicker.platform.saveFile(
      dialogTitle: l10n.menuCadangkan,
      fileName: 'ambang-cadangan-$tgl.json',
      type: FileType.custom,
      allowedExtensions: const ['json'],
      bytes: Uint8List.fromList(utf8.encode(teks)),
    );
    if (jalur != null) _info(l10n.cadanganTersimpan);
  }

  Future<void> _pulihkan() async {
    final l10n = AppLocalizations.of(context);
    final uid = ref.read(uidProvider);
    if (uid == null) return;
    final ya = await konfirmasi(
      context,
      judul: l10n.konfirmasiPulihJudul,
      isi: l10n.konfirmasiPulihIsi,
      aksi: l10n.tombolYaPulihkan,
    );
    if (!ya) return;
    final pilihan = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['json'],
      withData: true,
    );
    final bytes = pilihan?.files.single.bytes;
    if (bytes == null) return;
    try {
      final h = await ref.read(cadanganRepositoryProvider).pulihkan(uid, utf8.decode(bytes));
      ref.invalidate(ringkasanProvider);
      _info(l10n.pulihHasil(h.sesi, h.dilewati));
    } on FormatException {
      _info(l10n.pulihGagal);
    }
  }

  Future<void> _keluar() async {
    final l10n = AppLocalizations.of(context);
    final ya = await konfirmasi(
      context,
      judul: l10n.konfirmasiKeluarJudul,
      isi: l10n.konfirmasiKeluarIsi,
      aksi: l10n.tombolYaKeluar,
      bahaya: true,
    );
    if (ya) await ref.read(authRepositoryProvider).keluar();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tema = Theme.of(context).textTheme;
    final p = context.palet;
    final akun = ref.watch(akunProvider).valueOrNull;
    final admin = ref.watch(adminProvider);
    final nama = _nama.text.trim().isNotEmpty ? _nama.text.trim() : (akun?.nama ?? '');

    Widget bagian(String judul) => Padding(
          padding: const EdgeInsets.only(top: AmbangJarak.s6, bottom: AmbangJarak.s2),
          child: Text(judul, style: tema.titleLarge),
        );

    return Scaffold(
      body: SafeArea(
        child: !_siap
            ? const Center(child: CircularProgressIndicator())
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: ListView(
                    padding: const EdgeInsets.all(AmbangJarak.s4),
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 32,
                            backgroundColor: p.utamaLatar,
                            foregroundImage:
                                akun?.foto == null ? null : NetworkImage(akun!.foto!),
                            child: Text(
                              nama.isEmpty ? '?' : nama.characters.first.toUpperCase(),
                              style: tema.headlineMedium?.copyWith(color: p.utama),
                            ),
                          ),
                          const SizedBox(width: AmbangJarak.s4),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(nama.isEmpty ? l10n.profilJudul : nama, style: tema.headlineMedium),
                                Text(
                                  akun == null
                                      ? ''
                                      : (akun.tamu ? l10n.profilTamu : (akun.email ?? '')),
                                  style: tema.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      bagian(l10n.profilBelajar),
                      TextField(
                        controller: _nama,
                        textCapitalization: TextCapitalization.words,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(labelText: l10n.profilNama),
                      ),
                      const SizedBox(height: AmbangJarak.s3),
                      TextField(
                        controller: _formasi,
                        decoration: InputDecoration(labelText: l10n.profilFormasi),
                      ),
                      const SizedBox(height: AmbangJarak.s3),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.event, color: p.biru),
                        title: Text(l10n.profilTanggalUjian),
                        subtitle: Text(
                          _tanggal == null
                              ? l10n.profilBelumDiisi
                              : DateFormat.yMMMMEEEEd('id').format(_tanggal!),
                        ),
                        trailing: _tanggal == null
                            ? null
                            : IconButton(
                                tooltip: l10n.profilHapusTanggal,
                                icon: const Icon(Icons.clear),
                                onPressed: _hapusTanggal,
                              ),
                        onTap: _pilihTanggal,
                      ),
                      const SizedBox(height: AmbangJarak.s3),
                      TextField(
                        controller: _target,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: l10n.profilTargetHarian,
                          helperText: l10n.profilTargetBantuan,
                        ),
                      ),
                      const SizedBox(height: AmbangJarak.s4),
                      FilledButton(onPressed: _simpan, child: Text(l10n.editorSimpan)),
                      bagian(l10n.pengingatJudul),
                      Text(l10n.pengingatKet, style: tema.bodyMedium),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(l10n.pengingatAktif),
                        value: _pengingat.aktif,
                        onChanged: (v) => _ubahPengingat(_pengingat.salin(aktif: v)),
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        enabled: _pengingat.aktif,
                        leading: Icon(Icons.notifications_none, color: p.biru),
                        title: Text(l10n.pengingatJam),
                        trailing: Text(
                          '${_pengingat.jam.toString().padLeft(2, '0')}.${_pengingat.menit.toString().padLeft(2, '0')}',
                          style: context.teksAmbang.angka,
                        ),
                        onTap: _pengingat.aktif ? _pilihJam : null,
                      ),
                      bagian(l10n.profilData),
                      Text(l10n.profilCadangKet, style: tema.bodyMedium),
                      const SizedBox(height: AmbangJarak.s3),
                      Wrap(
                        spacing: AmbangJarak.s2,
                        runSpacing: AmbangJarak.s2,
                        children: [
                          OutlinedButton.icon(
                            onPressed: _cadangkan,
                            icon: const Icon(Icons.download),
                            label: Text(l10n.menuCadangkan),
                          ),
                          OutlinedButton.icon(
                            onPressed: _pulihkan,
                            icon: const Icon(Icons.upload),
                            label: Text(l10n.menuPulihkan),
                          ),
                        ],
                      ),
                      bagian(l10n.profilAkun),
                      if (admin)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.admin_panel_settings_outlined),
                          title: Text(l10n.menuAdmin),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => context.push('/admin'),
                        ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.history),
                        title: Text(l10n.riwayatJudul),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.push('/riwayat'),
                      ),
                      const SizedBox(height: AmbangJarak.s2),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: p.gugur,
                          side: BorderSide(color: p.gugur, width: AmbangGaris.tebal),
                        ),
                        onPressed: _keluar,
                        icon: const Icon(Icons.logout),
                        label: Text(l10n.menuKeluar),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Soal harian
// ---------------------------------------------------------------------------

final _harianProvider = FutureProvider.autoDispose<SoalHarian?>((ref) async {
  final uid = ref.watch(uidProvider);
  if (uid == null) return null;
  return ref.watch(kebiasaanRepositoryProvider).soalHarian(uid);
});

class SoalHarianPage extends ConsumerWidget {
  const SoalHarianPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(_harianProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.soalHarianJudul)),
      body: SafeArea(
        child: async.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text(l10n.galatMemuat)),
          data: (s) => s == null
              ? Center(child: Text(l10n.paketKosong))
              : _Isi(s: s),
        ),
      ),
    );
  }
}

class _Isi extends ConsumerWidget {
  const _Isi({required this.s});

  final SoalHarian s;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tema = Theme.of(context).textTheme;
    final dijawab = s.labelDijawab;
    final tkp = s.soal.subtes == 'TKP';

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView(
          padding: const EdgeInsets.all(AmbangJarak.s4),
          children: [
            Text('${s.soal.subtes} · ${namaTopik(s.soal.topik)}', style: tema.bodySmall),
            const SizedBox(height: AmbangJarak.s2),
            Text(s.soal.stem, style: context.teksAmbang.soal),
            const SizedBox(height: AmbangJarak.s3),
            for (final o in s.opsi)
              GelembungOpsi(
                label: o.label,
                teks: o.teks,
                dipilih: o.label == dijawab,
                penilaian: dijawab == null || tkp
                    ? PenilaianOpsi.tidakAda
                    : o.label == s.kunci
                        ? PenilaianOpsi.benar
                        : (o.label == dijawab ? PenilaianOpsi.salah : PenilaianOpsi.tidakAda),
                catatan: dijawab != null && tkp ? l10n.bobotOpsi(o.bobot) : null,
                onTap: dijawab != null
                    ? null
                    : () async {
                        final uid = ref.read(uidProvider);
                        if (uid == null) return;
                        await ref.read(kebiasaanRepositoryProvider).jawabHarian(uid, o.label);
                        ref.invalidate(_harianProvider);
                        ref.invalidate(ringkasanProvider);
                        ref.read(pengingatServiceProvider).batalkanHariIni();
                      },
              ),
            if (dijawab != null) ...[
              const SizedBox(height: AmbangJarak.s3),
              if (!tkp)
                Text(
                  dijawab == s.kunci ? l10n.harianBenar : l10n.harianSalah(s.kunci),
                  style: tema.titleMedium,
                ),
              const SizedBox(height: AmbangJarak.s2),
              Text(s.soal.penjelasan, style: context.teksAmbang.soal),
              const SizedBox(height: AmbangJarak.s6),
              FilledButton(
                onPressed: () => mulaiLatihanCepat(context, ref),
                child: Text(l10n.harianLanjut),
              ),
              const SizedBox(height: AmbangJarak.s2),
              OutlinedButton(
                onPressed: () => context.pop(),
                child: Text(l10n.tombolTutup),
              ),
            ] else
              Padding(
                padding: const EdgeInsets.only(top: AmbangJarak.s3),
                child: Text(l10n.harianSatuKali, style: tema.bodySmall),
              ),
          ],
        ),
      ),
    );
  }
}
