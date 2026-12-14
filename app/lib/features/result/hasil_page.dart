import 'package:ambang_core/ambang_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/db/app_database.dart';
import '../../core/l10n/gen/app_localizations.dart';
import '../../core/providers.dart';
import '../exam/ujian_repository.dart';
import '../stats/statistik_page.dart';
import 'batang_ambang.dart';

final hasilProvider = FutureProvider.autoDispose.family<HasilUjian, String>(
  (ref, id) => ref.watch(ujianRepositoryProvider).ambilHasil(id),
);

class HasilPage extends ConsumerWidget {
  const HasilPage({super.key, required this.attemptId, this.waktuHabis = false});

  final String attemptId;
  final bool waktuHabis;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(hasilProvider(attemptId));

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(l10n.hasilTitle),
        actions: [
          IconButton(
            tooltip: l10n.tombolBeranda,
            icon: const Icon(Icons.home_outlined),
            onPressed: () => context.go('/'),
          ),
        ],
      ),
      body: SafeArea(
        child: async.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text(l10n.galatMemuat)),
          data: (h) => _IsiHasil(h: h, attemptId: attemptId, waktuHabis: waktuHabis),
        ),
      ),
    );
  }
}

class _IsiHasil extends ConsumerWidget {
  const _IsiHasil({required this.h, required this.attemptId, required this.waktuHabis});

  final HasilUjian h;
  final String attemptId;
  final bool waktuHabis;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tema = Theme.of(context).textTheme;
    final p = context.palet;
    final s = h.skor;
    final stat = ref.watch(statistikProvider).valueOrNull;
    final lemah = stat == null
        ? null
        : (topikTerlemah(stat.topik).firstOrNull ??
            topikTerlemah(stat.topik, minimalSoal: 1).firstOrNull);
    final penuh = h.paket.jenis == 'simulasi_penuh';

    final daftar = [
      SelisihAmbang(
        subtes: Subtes.twk, nilai: s.twk, batas: s.pgTwk,
        maks: s.jumlahTwk * s.poinBenar, poinBenar: s.poinBenar,
      ),
      SelisihAmbang(
        subtes: Subtes.tiu, nilai: s.tiu, batas: s.pgTiu,
        maks: s.jumlahTiu * s.poinBenar, poinBenar: s.poinBenar,
      ),
      SelisihAmbang(
        subtes: Subtes.tkp, nilai: s.tkp, batas: s.pgTkp,
        maks: s.jumlahTkp * 5, poinBenar: s.poinBenar,
      ),
    ].where((x) => x.maks > 0).toList();

    final maksTotal = daftar.fold<int>(0, (a, x) => a + x.maks);
    final diBawah = jumlahDiBawahBatas(daftar);

    // Isi batang sekali saat layar dibuka; hormati pengaturan reduce motion.
    final kurangiGerak = MediaQuery.disableAnimationsOf(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView(
          padding: const EdgeInsets.all(AmbangJarak.s4),
          children: [
            if (waktuHabis)
              Container(
                margin: const EdgeInsets.only(bottom: AmbangJarak.s4),
                padding: const EdgeInsets.all(AmbangJarak.s3),
                decoration: BoxDecoration(
                  border: Border.all(color: p.penanda, width: AmbangGaris.tebal),
                  borderRadius: BorderRadius.circular(AmbangRadius.input),
                ),
                child: Text(l10n.waktuHabis, style: tema.bodyLarge),
              ),
            Text(l10n.hasilJudul(h.paket.judul), style: tema.headlineMedium),
            const SizedBox(height: AmbangJarak.s1),
            Text(
              l10n.totalSkor(s.total, maksTotal),
              style: context.teksAmbang.angka.copyWith(fontSize: 20),
            ),
            if (penuh) ...[
              const SizedBox(height: AmbangJarak.s2),
              Text(
                diBawah == 0 ? l10n.ringkasanSemuaMemenuhi : l10n.ringkasanDiBawahBatas(diBawah),
                style: tema.bodyLarge,
              ),
            ],
            const SizedBox(height: AmbangJarak.s6),
            if (penuh)
              TweenAnimationBuilder<double>(
                tween: Tween(begin: kurangiGerak ? 1 : 0, end: 1),
                duration: kurangiGerak ? Duration.zero : const Duration(milliseconds: 700),
                curve: Curves.easeOutCubic,
                builder: (context, progres, _) => Column(
                  children: [
                    for (final x in daftar) _BarisAmbang(selisih: x, progres: progres),
                  ],
                ),
              )
            else
              for (final x in daftar) _BarisParsial(selisih: x, skor: s),
            if (penuh && s.lulusAmbang) ...[
              const SizedBox(height: AmbangJarak.s2),
              Text(l10n.pernyataanHasilLulus, style: tema.bodyMedium),
            ],
            const SizedBox(height: AmbangJarak.s6),
            FilledButton(
              onPressed: () => context.push('/pembahasan/$attemptId'),
              child: Text(l10n.tombolLihatPembahasan),
            ),
            if (lemah != null) ...[
              const SizedBox(height: AmbangJarak.s3),
              OutlinedButton(
                onPressed: () => mulaiLatihanTopik(context, ref, lemah.topik),
                child: Text(l10n.tombolLatihTerlemah),
              ),
              Padding(
                padding: const EdgeInsets.only(top: AmbangJarak.s1),
                child: Text(namaTopik(lemah.topik),
                    textAlign: TextAlign.center, style: tema.bodySmall),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BarisAmbang extends StatelessWidget {
  const _BarisAmbang({required this.selisih, required this.progres});

  final SelisihAmbang selisih;
  final double progres;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tema = Theme.of(context).textTheme;
    final p = context.palet;
    final s = selisih;
    final warna = s.memenuhi ? p.terjawab : p.gugur;

    final detail = s.memenuhi
        ? l10n.diAtasBatas(s.selisih)
        : s.soalKurang != null
            ? l10n.kurangSetaraSoal(s.poinKurang, s.soalKurang!)
            : l10n.kurangPoin(s.poinKurang);

    return Padding(
      padding: const EdgeInsets.only(bottom: AmbangJarak.s5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Ikon menyertai warna: status tidak hanya bergantung warna.
              Icon(s.memenuhi ? Icons.check_circle_outline : Icons.error_outline, color: warna, size: 20),
              const SizedBox(width: AmbangJarak.s2),
              Text(s.subtes.kode, style: tema.titleMedium),
              const Spacer(),
              Text(l10n.nilaiDari(s.nilai, s.maks), style: context.teksAmbang.angka),
            ],
          ),
          const SizedBox(height: AmbangJarak.s2),
          BatangAmbang(selisih: s, progres: progres),
          const SizedBox(height: AmbangJarak.s1),
          Wrap(
            spacing: AmbangJarak.s3,
            children: [
              Text(l10n.batasLabel(s.batas), style: tema.bodySmall),
              Text(detail, style: tema.bodySmall?.copyWith(color: warna, fontWeight: FontWeight.w700)),
            ],
          ),
        ],
      ),
    );
  }
}

/// Paket per subtes atau per topik: tidak ada ambang resmi, tampilkan akurasi.
class _BarisParsial extends StatelessWidget {
  const _BarisParsial({required this.selisih, required this.skor});

  final SelisihAmbang selisih;
  final ScoreRow skor;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tema = Theme.of(context).textTheme;
    final s = selisih;
    final jumlah = switch (s.subtes) {
      Subtes.twk => skor.jumlahTwk,
      Subtes.tiu => skor.jumlahTiu,
      Subtes.tkp => skor.jumlahTkp,
    };
    final benar = switch (s.subtes) {
      Subtes.twk => skor.benarTwk,
      Subtes.tiu => skor.benarTiu,
      Subtes.tkp => null,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: AmbangJarak.s4),
      child: Row(
        children: [
          Text(s.subtes.kode, style: tema.titleMedium),
          const Spacer(),
          Text(
            benar == null
                ? l10n.nilaiDari(s.nilai, s.maks)
                : l10n.benarDari(benar, jumlah),
            style: context.teksAmbang.angka,
          ),
        ],
      ),
    );
  }
}
