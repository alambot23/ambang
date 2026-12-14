import 'package:ambang_core/ambang_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/gen/app_localizations.dart';
import '../../core/notif/pengingat.dart';
import 'gelembung_opsi.dart';
import 'grid_nomor_sheet.dart';
import 'timer_ujian.dart';
import 'ujian_controller.dart';
import 'ujian_repository.dart';

class UjianPage extends ConsumerStatefulWidget {
  const UjianPage({super.key, required this.attemptId});

  final String attemptId;

  @override
  ConsumerState<UjianPage> createState() => _UjianPageState();
}

class _UjianPageState extends ConsumerState<UjianPage> with WidgetsBindingObserver {
  late final _provider = ujianControllerProvider(widget.attemptId);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final c = ref.read(_provider.notifier);
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      c.jeda();
    } else if (state == AppLifecycleState.resumed) {
      c.lanjutkan();
    }
  }

  Future<void> _kumpulkan({bool otomatis = false}) async {
    final skor = await ref.read(_provider.notifier).kumpulkan(otomatis: otomatis);
    if (skor == null || !mounted) return;
    context.go('/hasil/${widget.attemptId}${otomatis ? '?habis=1' : ''}');
  }

  Future<void> _mintaKumpul(UjianState s) async {
    final l10n = AppLocalizations.of(context);
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.tombolKumpulkan),
        content: Text(
          s.jumlahKosong == 0 && s.jumlahRagu == 0
              ? l10n.dialogKumpulLengkap
              : l10n.dialogKumpul(s.jumlahKosong, s.jumlahRagu),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.tombolBatal)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l10n.tombolKumpulkan)),
        ],
      ),
    );
    if (ya == true) await _kumpulkan();
  }

  Future<void> _bukaGrid(UjianState s) async {
    final aksi = await tampilkanGridNomor(context, s);
    if (!mounted) return;
    switch (aksi) {
      case KeSoal(:final indeks):
        ref.read(_provider.notifier).ke(indeks);
      case MintaKumpul():
        await _mintaKumpul(s);
      case null:
        break;
    }
  }

  Future<void> _konfirmasiKeluar() async {
    final l10n = AppLocalizations.of(context);
    final keluar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.keluarUjianJudul),
        content: Text(l10n.keluarUjianIsi),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.tombolBatal)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l10n.tombolKeluar)),
        ],
      ),
    );
    if (keluar == true && mounted) context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(_provider);

    return async.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AmbangJarak.s6),
            child: Text(l10n.galatMemuat, style: Theme.of(context).textTheme.bodyLarge),
          ),
        ),
      ),
      data: (s) {
        if (!s.muatan.berjalan) {
          // Sesi sudah ditutup (misalnya dibuka dari tautan lama): ke hasil.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) context.go('/hasil/${widget.attemptId}');
          });
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _konfirmasiKeluar();
          },
          child: _bangun(context, s),
        );
      },
    );
  }

  Widget _bangun(BuildContext context, UjianState s) {
    final l10n = AppLocalizations.of(context);
    final tema = Theme.of(context).textTheme;
    final c = ref.read(_provider.notifier);
    final item = s.soalSaatIni;
    final j = s.jawabanSaatIni;
    final terakhir = s.indeks == s.jumlahSoal - 1;
    final latihan = s.muatan.modeLatihan;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          tooltip: l10n.tombolKeluar,
          icon: const Icon(Icons.close),
          onPressed: _konfirmasiKeluar,
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(latihan ? l10n.judulUjianLatihan : l10n.judulUjianSimulasi, style: tema.titleMedium),
            Text(
              l10n.posisiSoal(item.soal.subtes, s.indeks + 1, s.jumlahSoal),
              style: tema.bodySmall,
            ),
          ],
        ),
        actions: [
          TimerUjian(
            jam: c.jam,
            kedaluwarsaMs: s.muatan.attempt.expiresAt,
            onHabis: () => _kumpulkan(otomatis: true),
          ),
          IconButton(
            tooltip: l10n.tombolGrid,
            icon: const Icon(Icons.grid_view),
            onPressed: () => _bukaGrid(s),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                key: ValueKey(item.soal.id),
                padding: const EdgeInsets.all(AmbangJarak.s4),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: AmbangFont.lebarSoalMaks),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.soal.stem, style: context.teksAmbang.soal),
                        const SizedBox(height: AmbangJarak.s5),
                        for (final o in item.opsi)
                          GelembungOpsi(
                            label: o.label,
                            teks: o.teks,
                            dipilih: j.label == o.label,
                            onTap: () {
                              c.pilih(o.label);
                              // Hari ini sudah menjawab: pengingat hari ini tidak perlu.
                              ref.read(pengingatServiceProvider).batalkanHariIni();
                            },
                            penilaian: _penilaian(latihan, item, j, o.label),
                            catatan: latihan && j.terjawab && item.subtes == Subtes.tkp
                                ? l10n.bobotOpsi(o.bobot)
                                : null,
                          ),
                        if (latihan && j.terjawab) _PanelPembahasan(item: item),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            _BilahBawah(
              latihan: latihan,
              terjawab: j.terjawab,
              benar: j.terjawab && item.subtes != Subtes.tkp ? j.label == item.labelTerbaik : null,
              kunci: item.labelTerbaik,
              tkp: item.subtes == Subtes.tkp,
              ragu: j.ragu,
              pertama: s.indeks == 0,
              terakhir: terakhir,
              onRagu: c.tandaiRagu,
              onSebelumnya: c.sebelumnya,
              onLanjut: terakhir ? () => _mintaKumpul(s) : c.berikutnya,
            ),
          ],
        ),
      ),
    );
  }

  /// Mode latihan menilai TWK/TIU begitu soal dijawab. TKP tidak punya satu
  /// kunci; bobot tiap opsi ditampilkan sebagai catatan.
  PenilaianOpsi _penilaian(bool latihan, SoalUjian item, JawabanUi j, String label) {
    if (!latihan || !j.terjawab || item.subtes == Subtes.tkp) return PenilaianOpsi.tidakAda;
    if (label == item.labelTerbaik) return PenilaianOpsi.benar;
    if (label == j.label) return PenilaianOpsi.salah;
    return PenilaianOpsi.tidakAda;
  }
}

class _PanelPembahasan extends StatelessWidget {
  const _PanelPembahasan({required this.item});

  final SoalUjian item;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palet;
    return Container(
      margin: const EdgeInsets.only(top: AmbangJarak.s4),
      padding: const EdgeInsets.only(top: AmbangJarak.s4),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: p.garis, width: AmbangGaris.tebal)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.pembahasanJudul, style: Theme.of(context).textTheme.titleMedium),
          if (item.subtes != Subtes.tkp)
            Padding(
              padding: const EdgeInsets.only(top: AmbangJarak.s1),
              child: Text(
                l10n.kunciJawaban(item.labelTerbaik),
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
          const SizedBox(height: AmbangJarak.s2),
          Text(item.soal.penjelasan, style: context.teksAmbang.soal),
        ],
      ),
    );
  }
}

/// Bilah bawah: di mode latihan, setelah dijawab muncul umpan balik berwarna
/// dan tombol Lanjut selebar layar (alur ala Duolingo).
class _BilahBawah extends StatelessWidget {
  const _BilahBawah({
    required this.latihan,
    required this.terjawab,
    required this.benar,
    required this.kunci,
    required this.tkp,
    required this.ragu,
    required this.pertama,
    required this.terakhir,
    required this.onRagu,
    required this.onSebelumnya,
    required this.onLanjut,
  });

  final bool latihan;
  final bool terjawab;
  final bool? benar;
  final String kunci;
  final bool tkp;
  final bool ragu;
  final bool pertama;
  final bool terakhir;
  final VoidCallback onRagu;
  final VoidCallback onSebelumnya;
  final VoidCallback onLanjut;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tema = Theme.of(context).textTheme;
    final p = context.palet;
    final umpanBalik = latihan && terjawab;
    final warna = benar == null ? p.biru : (benar! ? p.terjawab : p.gugur);

    return Container(
      decoration: BoxDecoration(
        color: umpanBalik ? p.permukaan : p.kertas,
        border: Border(top: BorderSide(color: p.garis, width: AmbangGaris.tebal)),
      ),
      padding: const EdgeInsets.all(AmbangJarak.s3),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (umpanBalik)
            Padding(
              padding: const EdgeInsets.only(bottom: AmbangJarak.s2),
              child: Row(
                children: [
                  Icon(
                    benar == null ? Icons.check_circle_outline : (benar! ? Icons.check_circle : Icons.cancel),
                    color: warna,
                  ),
                  const SizedBox(width: AmbangJarak.s2),
                  Text(
                    benar == null
                        ? l10n.feedbackTkp
                        : (benar! ? l10n.feedbackBenar : l10n.feedbackSalah),
                    style: tema.titleMedium?.copyWith(color: warna),
                  ),
                  if (benar == false) ...[
                    const Spacer(),
                    Text(l10n.kunciIs(kunci), style: tema.titleSmall),
                  ],
                ],
              ),
            ),
          Row(
            children: [
              IconButton.outlined(
                tooltip: l10n.tombolSebelumnya,
                onPressed: pertama ? null : onSebelumnya,
                icon: const Icon(Icons.arrow_back),
              ),
              const SizedBox(width: AmbangJarak.s2),
              IconButton.outlined(
                tooltip: l10n.tombolTandaiRagu,
                onPressed: onRagu,
                isSelected: ragu,
                style: ragu ? IconButton.styleFrom(side: BorderSide(color: p.penanda, width: 3)) : null,
                icon: Icon(ragu ? Icons.flag : Icons.outlined_flag),
              ),
              const SizedBox(width: AmbangJarak.s3),
              Expanded(
                child: FilledButton(
                  onPressed: onLanjut,
                  child: Text(terakhir ? l10n.tombolKumpulkan : l10n.tombolLanjut),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
