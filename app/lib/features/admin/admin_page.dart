import 'dart:convert';

import 'package:ambang_core/ambang_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../core/db/app_database.dart';
import '../../core/db/mapper.dart';
import '../../core/l10n/gen/app_localizations.dart';
import '../../core/ui/konfirmasi.dart';
import '../../core/providers.dart';
import '../../core/startup.dart';
import 'bank_soal_repository.dart';
import 'laporan_repository.dart';

/// Seeder admin: impor soal dari JSON, kelola status, dan rakit paket.
/// Hanya tampil untuk admin (AppConfig.adalahAdmin) dan dijaga di router.
class AdminPage extends StatelessWidget {
  const AdminPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.adminJudul),
          bottom: TabBar(
            tabs: [
              Tab(text: l10n.adminTabImpor),
              Tab(text: l10n.adminTabBank),
              Tab(text: l10n.adminTabPaket),
              Tab(text: l10n.adminTabLaporan),
            ],
          ),
        ),
        body: const SafeArea(
          child: TabBarView(children: [_TabImpor(), _TabBank(), _TabPaket(), _TabLaporan()]),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Impor
// ---------------------------------------------------------------------------

class _TabImpor extends ConsumerStatefulWidget {
  const _TabImpor();

  @override
  ConsumerState<_TabImpor> createState() => _TabImporState();
}

class _TabImporState extends ConsumerState<_TabImpor> with AutomaticKeepAliveClientMixin {
  final _teks = TextEditingController();
  HasilImpor? _hasil;
  bool _proses = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _teks.dispose();
    super.dispose();
  }

  Future<void> _pilihBerkas() async {
    final pilihan = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['json', 'csv'],
      withData: true,
    );
    final bytes = pilihan?.files.single.bytes;
    if (bytes == null) return;
    _teks.text = utf8.decode(bytes);
    await _impor();
  }

  Future<void> _impor() async {
    if (_teks.text.trim().isEmpty) return;
    setState(() => _proses = true);
    final hasil = await ref.read(bankSoalRepositoryProvider).imporJson(_teks.text, asal: 'admin');
    if (!mounted) return;
    setState(() {
      _hasil = hasil;
      _proses = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = AppLocalizations.of(context);
    final tema = Theme.of(context).textTheme;
    final p = context.palet;
    final hasil = _hasil;

    return ListView(
      padding: const EdgeInsets.all(AmbangJarak.s4),
      children: [
        Text(l10n.imporPetunjuk, style: tema.bodyMedium),
        const SizedBox(height: AmbangJarak.s4),
        OutlinedButton.icon(
          onPressed: _proses ? null : _pilihBerkas,
          icon: const Icon(Icons.upload_file),
          label: Text(l10n.imporPilihBerkas),
        ),
        const SizedBox(height: AmbangJarak.s4),
        TextField(
          controller: _teks,
          minLines: 6,
          maxLines: 12,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          decoration: InputDecoration(labelText: l10n.imporTempel, alignLabelWithHint: true),
        ),
        const SizedBox(height: AmbangJarak.s3),
        FilledButton(
          onPressed: _proses ? null : _impor,
          child: Text(l10n.imporTombol),
        ),
        if (hasil != null) ...[
          const SizedBox(height: AmbangJarak.s5),
          Row(
            children: [
              Icon(
                hasil.berhasil ? Icons.check_circle_outline : Icons.error_outline,
                color: hasil.berhasil ? p.terjawab : p.gugur,
              ),
              const SizedBox(width: AmbangJarak.s2),
              Expanded(
                child: Text(
                  hasil.berhasil
                      ? l10n.imporBerhasil(hasil.jumlah)
                      : l10n.imporGagal(hasil.kesalahan.length),
                  style: tema.titleMedium,
                ),
              ),
            ],
          ),
          for (final k in hasil.kesalahan.take(50))
            Padding(
              padding: const EdgeInsets.only(top: AmbangJarak.s2),
              child: SelectableText(k, style: tema.bodySmall),
            ),
          if (hasil.kesalahan.length > 50)
            Padding(
              padding: const EdgeInsets.only(top: AmbangJarak.s2),
              child: Text(l10n.imporSisaKesalahan(hasil.kesalahan.length - 50), style: tema.bodySmall),
            ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Bank soal
// ---------------------------------------------------------------------------

const _semuaStatus = ['draft', 'review', 'published', 'retired'];

class _TabBank extends ConsumerStatefulWidget {
  const _TabBank();

  @override
  ConsumerState<_TabBank> createState() => _TabBankState();
}

class _TabBankState extends ConsumerState<_TabBank> with AutomaticKeepAliveClientMixin {
  String? _subtes;

  @override
  bool get wantKeepAlive => true;

  String _namaStatus(AppLocalizations l10n, String s) => switch (s) {
        'draft' => l10n.statusSoalDraft,
        'review' => l10n.statusSoalReview,
        'published' => l10n.statusSoalTerbit,
        _ => l10n.statusSoalPensiun,
      };

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = AppLocalizations.of(context);
    final tema = Theme.of(context).textTheme;
    final p = context.palet;
    final repo = ref.watch(bankSoalRepositoryProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(AmbangJarak.s4),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: AmbangJarak.s2,
              runSpacing: AmbangJarak.s2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: () => context.push('/admin/soal'),
                  icon: const Icon(Icons.add),
                  label: Text(l10n.editorBaru),
                ),
                ChoiceChip(
                  label: Text(l10n.filterSemua),
                  selected: _subtes == null,
                  onSelected: (_) => setState(() => _subtes = null),
                ),
                for (final s in Subtes.values)
                  ChoiceChip(
                    label: Text(s.kode),
                    selected: _subtes == s.kode,
                    onSelected: (_) => setState(() => _subtes = s.kode),
                  ),
              ],
            ),
          ),
        ),
        Expanded(
          child: StreamBuilder<List<QuestionRow>>(
            stream: repo.pantau(subtes: _subtes),
            builder: (context, snap) {
              final daftar = snap.data;
              if (daftar == null) return const Center(child: CircularProgressIndicator());
              final jumlah = <String, int>{};
              for (final q in daftar) {
                jumlah.update(q.status, (n) => n + 1, ifAbsent: () => 1);
              }
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AmbangJarak.s4),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        [
                          l10n.totalSoal(daftar.length),
                          for (final s in _semuaStatus)
                            if ((jumlah[s] ?? 0) > 0) '${_namaStatus(l10n, s)} ${jumlah[s]}',
                        ].join(' · '),
                        style: tema.bodySmall,
                      ),
                    ),
                  ),
                  const SizedBox(height: AmbangJarak.s2),
                  Expanded(
                    child: ListView.separated(
                      itemCount: daftar.length,
                      separatorBuilder: (_, __) =>
                          Divider(color: p.garis, height: AmbangGaris.tebal),
                      itemBuilder: (context, i) {
                        final q = daftar[i];
                        return ListTile(
                          title: Text(
                            q.stem,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: tema.bodyMedium,
                          ),
                          subtitle: Text(
                            '${q.id} · ${q.topik} · ${q.level} · ${_namaStatus(l10n, q.status)}',
                            style: tema.bodySmall,
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: l10n.editorUbah,
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () => context.push('/admin/soal?id=${q.id}'),
                              ),
                              PopupMenuButton<String>(
                                tooltip: l10n.ubahStatus,
                                onSelected: (s) async {
                                  final ya = await konfirmasi(
                                    context,
                                    judul: l10n.konfirmasiStatusJudul,
                                    isi: l10n.konfirmasiStatusIsi(q.id, _namaStatus(l10n, s)),
                                    aksi: l10n.tombolYaUbah,
                                  );
                                  if (ya) await repo.ubahStatus(q.id, s);
                                },
                                itemBuilder: (_) => [
                                  for (final s in _semuaStatus)
                                    if (s != q.status)
                                      PopupMenuItem(value: s, child: Text(_namaStatus(l10n, s))),
                                ],
                              ),
                            ],
                          ),
                          onTap: () => _lihat(context, repo, q),
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _lihat(BuildContext context, BankSoalRepository repo, QuestionRow q) async {
    final opsi = await repo.opsiSoal(q.id);
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.8),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AmbangJarak.s4, 0, AmbangJarak.s4, AmbangJarak.s4,
            ),
            children: [
              Text(q.id, style: Theme.of(ctx).textTheme.titleMedium),
              const SizedBox(height: AmbangJarak.s2),
              Text(q.stem, style: ctx.teksAmbang.soal),
              const SizedBox(height: AmbangJarak.s3),
              for (final o in opsi)
                Padding(
                  padding: const EdgeInsets.only(bottom: AmbangJarak.s2),
                  child: Text('${o.label}. ${o.teks}  (${o.bobot})', style: ctx.teksAmbang.soal),
                ),
              const SizedBox(height: AmbangJarak.s2),
              Text(q.penjelasan, style: Theme.of(ctx).textTheme.bodyMedium),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Rakit paket
// ---------------------------------------------------------------------------

class _TabPaket extends ConsumerStatefulWidget {
  const _TabPaket();

  @override
  ConsumerState<_TabPaket> createState() => _TabPaketState();
}

class _TabPaketState extends ConsumerState<_TabPaket> with AutomaticKeepAliveClientMixin {
  String _jenis = 'simulasi_penuh';
  String _configId = 'skd_cpns_2026_umum';
  Subtes _subtes = Subtes.twk;
  String? _topik;
  final _judul = TextEditingController();
  final _maks = TextEditingController();
  String? _pesan;
  bool _sukses = false;
  bool _proses = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _judul.dispose();
    _maks.dispose();
    super.dispose();
  }

  Future<void> _rakit(List<ConfigRow> configs) async {
    final l10n = AppLocalizations.of(context);
    final judul = _judul.text.trim();
    if (judul.isEmpty) {
      setState(() {
        _sukses = false;
        _pesan = l10n.rakitJudulWajib;
      });
      return;
    }
    final cfg = configs.firstWhere((c) => c.id == _configId, orElse: () => configs.first);
    setState(() => _proses = true);
    final hasil = await ref.read(bankSoalRepositoryProvider).rakitPaket(
          judul: judul,
          jenis: _jenis,
          config: configDariRow(cfg),
          subtes: _jenis == 'per_subtes' ? _subtes : null,
          topik: _jenis == 'per_topik' ? _topik : null,
          maks: int.tryParse(_maks.text.trim()),
        );
    if (!mounted) return;
    setState(() {
      _proses = false;
      switch (hasil) {
        case RakitBerhasil(:final idSoal):
          _sukses = true;
          _pesan = l10n.rakitBerhasil(idSoal.length);
          _judul.clear();
        case RakitGagal(:final subtes, :final butuh, :final tersedia):
          _sukses = false;
          _pesan = l10n.rakitGagal(subtes.kode, butuh, tersedia);
      }
    });
  }

  Future<void> _muatUlangSeed() async {
    final l10n = AppLocalizations.of(context);
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.seedUlangJudul),
        content: Text(l10n.seedUlangIsi),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.tombolBatal)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l10n.seedUlangTombol)),
        ],
      ),
    );
    if (ya != true) return;
    setState(() => _proses = true);
    try {
      await ref.read(seedServiceProvider).pastikanSeed(rootBundle, paksa: true);
      if (!mounted) return;
      setState(() {
        _sukses = true;
        _pesan = l10n.seedUlangSelesai;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _sukses = false;
        _pesan = '$e';
      });
    } finally {
      if (mounted) setState(() => _proses = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = AppLocalizations.of(context);
    final tema = Theme.of(context).textTheme;
    final p = context.palet;
    final repo = ref.watch(bankSoalRepositoryProvider);

    return FutureBuilder<List<ConfigRow>>(
      future: repo.daftarConfig(),
      builder: (context, snap) {
        final configs = snap.data;
        if (configs == null || configs.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!configs.any((c) => c.id == _configId)) _configId = configs.first.id;
        final topikJenis = kDaftarTopik.keys.toList()..sort();
        _topik ??= topikJenis.first;

        final jenis = {
          'simulasi_penuh': l10n.jenisSimulasiPenuh,
          'per_subtes': l10n.jenisPerSubtes,
          'per_topik': l10n.jenisPerTopik,
        };

        return ListView(
          padding: const EdgeInsets.all(AmbangJarak.s4),
          children: [
            DropdownButtonFormField<String>(
              initialValue: _jenis,
              decoration: InputDecoration(labelText: l10n.rakitJenis),
              items: [
                for (final e in jenis.entries) DropdownMenuItem(value: e.key, child: Text(e.value)),
              ],
              onChanged: (v) => setState(() => _jenis = v ?? _jenis),
            ),
            const SizedBox(height: AmbangJarak.s3),
            DropdownButtonFormField<String>(
              initialValue: _configId,
              decoration: InputDecoration(labelText: l10n.rakitProfil),
              items: [
                for (final c in configs) DropdownMenuItem(value: c.id, child: Text(c.nama)),
              ],
              onChanged: (v) => setState(() => _configId = v ?? _configId),
            ),
            if (_jenis == 'per_subtes') ...[
              const SizedBox(height: AmbangJarak.s3),
              DropdownButtonFormField<Subtes>(
                initialValue: _subtes,
                decoration: InputDecoration(labelText: l10n.rakitSubtes),
                items: [for (final s in Subtes.values) DropdownMenuItem(value: s, child: Text(s.kode))],
                onChanged: (v) => setState(() => _subtes = v ?? _subtes),
              ),
            ],
            if (_jenis == 'per_topik') ...[
              const SizedBox(height: AmbangJarak.s3),
              DropdownButtonFormField<String>(
                initialValue: _topik,
                isExpanded: true,
                decoration: InputDecoration(labelText: l10n.rakitTopik),
                items: [for (final t in topikJenis) DropdownMenuItem(value: t, child: Text(t))],
                onChanged: (v) => setState(() => _topik = v ?? _topik),
              ),
            ],
            if (_jenis != 'simulasi_penuh') ...[
              const SizedBox(height: AmbangJarak.s3),
              TextField(
                controller: _maks,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: l10n.rakitMaks),
              ),
            ],
            const SizedBox(height: AmbangJarak.s3),
            TextField(
              controller: _judul,
              decoration: InputDecoration(labelText: l10n.rakitJudul),
            ),
            const SizedBox(height: AmbangJarak.s4),
            FilledButton(
              onPressed: _proses ? null : () => _rakit(configs),
              child: Text(l10n.rakitTombol),
            ),
            if (_pesan != null)
              Padding(
                padding: const EdgeInsets.only(top: AmbangJarak.s4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      _sukses ? Icons.check_circle_outline : Icons.error_outline,
                      color: _sukses ? p.terjawab : p.gugur,
                    ),
                    const SizedBox(width: AmbangJarak.s2),
                    Expanded(child: SelectableText(_pesan!, style: tema.bodyMedium)),
                  ],
                ),
              ),
            const SizedBox(height: AmbangJarak.s8),
            Divider(color: p.garis),
            const SizedBox(height: AmbangJarak.s3),
            OutlinedButton(
              onPressed: _proses ? null : _muatUlangSeed,
              child: Text(l10n.seedUlangTombol),
            ),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Laporan soal (T-206)
// ---------------------------------------------------------------------------

String _namaAlasan(AppLocalizations l10n, String a) => switch (a) {
      'kunci_salah' => l10n.laporAlasanKunci,
      'ambigu' => l10n.laporAlasanAmbigu,
      'typo' => l10n.laporAlasanTypo,
      _ => l10n.laporAlasanLain,
    };

final _laporanProvider = StreamProvider.autoDispose<List<LaporanItem>>(
  (ref) => ref.watch(laporanRepositoryProvider).antrean(),
);

class _TabLaporan extends ConsumerWidget {
  const _TabLaporan();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tema = Theme.of(context).textTheme;
    final async = ref.watch(_laporanProvider);

    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text(l10n.galatMemuat)),
      data: (daftar) {
        if (daftar.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(AmbangJarak.s6),
              child: Text(l10n.laporKosong, style: tema.bodyLarge),
            ),
          );
        }
        return ListView.separated(
          itemCount: daftar.length,
          separatorBuilder: (_, __) => Divider(color: context.palet.garis, height: AmbangGaris.tebal),
          itemBuilder: (_, i) {
            final it = daftar[i];
            return ListTile(
              title: Text('${it.soal.id} · ${_namaAlasan(l10n, it.laporan.alasan)}'),
              subtitle: Text(
                [
                  if (it.laporan.catatan != null) it.laporan.catatan!,
                  it.soal.stem,
                ].join('\n'),
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
              ),
              isThreeLine: true,
              trailing: TextButton(
                onPressed: () async {
                  final ya = await konfirmasi(
                    context,
                    judul: l10n.konfirmasiLaporJudul,
                    isi: l10n.konfirmasiLaporIsi,
                    aksi: l10n.tombolYaSelesai,
                  );
                  if (ya) await ref.read(laporanRepositoryProvider).selesai(it.laporan.id);
                },
                child: Text(l10n.laporSelesai),
              ),
            );
          },
        );
      },
    );
  }
}
