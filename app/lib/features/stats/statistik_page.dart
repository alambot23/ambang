import 'package:ambang_core/ambang_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/db/mapper.dart';
import '../../core/l10n/gen/app_localizations.dart';
import '../../core/providers.dart';
import '../habit/kebiasaan_page.dart';
import 'statistik_repository.dart';

final statistikRepositoryProvider =
    Provider((ref) => StatistikRepository(ref.watch(databaseProvider)));

final statistikProvider = FutureProvider.autoDispose<DataStatistik>((ref) async {
  final uid = ref.watch(uidProvider);
  if (uid == null) {
    return const DataStatistik(topik: [], subtes: {}, tren: [], jumlahSesi: 0);
  }
  return ref.watch(statistikRepositoryProvider).muat(uid);
});

/// Menyiapkan paket latihan untuk [topik], memulai sesi latihan, lalu membuka
/// layar ujian. Dipakai dari halaman statistik dan halaman hasil.
Future<void> mulaiLatihanTopik(BuildContext context, WidgetRef ref, String topik) async {
  final l10n = AppLocalizations.of(context);
  final uid = ref.read(uidProvider);
  final pesan = ScaffoldMessenger.of(context);
  final router = GoRouter.of(context);
  if (uid == null) return;

  final bank = ref.read(bankSoalRepositoryProvider);
  final configs = await bank.daftarConfig();
  if (configs.isEmpty) {
    pesan.showSnackBar(SnackBar(content: Text(l10n.galatLatihan)));
    return;
  }
  final paketId = await bank.siapkanLatihanTopik(
    userId: uid,
    topik: topik,
    config: configDariRow(configs.first),
  );
  if (paketId == null) {
    pesan.showSnackBar(SnackBar(content: Text(l10n.galatLatihan)));
    return;
  }
  final sesi = await ref
      .read(ujianRepositoryProvider)
      .mulai(userId: uid, paketId: paketId, mode: 'latihan');
  router.go('/ujian/$sesi');
}

class StatistikPage extends ConsumerWidget {
  const StatistikPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(statistikProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.statistikJudul)),
      body: SafeArea(
        child: async.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text(l10n.galatMemuat)),
          data: (d) => d.kosong
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AmbangJarak.s6),
                    child: Text(l10n.statistikKosong,
                        style: Theme.of(context).textTheme.bodyLarge),
                  ),
                )
              : _Isi(d: d),
        ),
      ),
    );
  }
}

int _persen(double x) => (x * 100).round();

class _Isi extends ConsumerWidget {
  const _Isi({required this.d});

  final DataStatistik d;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tema = Theme.of(context).textTheme;
    final p = context.palet;
    final lemah = topikTerlemah(d.topik);
    final idLemah = {for (final t in lemah) t.topik};
    final kuat = [
      for (final t in d.topik.reversed)
        if (t.jumlah >= 2 && t.akurasi >= 0.6 && !idLemah.contains(t.topik)) t,
    ].take(3).toList();

    final terjawab = d.topik.fold<int>(0, (a, t) => a + t.terjawab);
    final skor = d.topik.fold<int>(0, (a, t) => a + t.skor);
    final maks = d.topik.fold<int>(0, (a, t) => a + t.skorMaks);
    final akurasi = maks == 0 ? 0.0 : skor / maks;
    final hariAktif = ref.watch(ringkasanProvider).valueOrNull?.hariAktif.length;

    Widget judul(String t) => Padding(
          padding: const EdgeInsets.only(top: AmbangJarak.s6, bottom: AmbangJarak.s3),
          child: Text(t, style: tema.titleLarge),
        );

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView(
          padding: const EdgeInsets.all(AmbangJarak.s4),
          children: [
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: AmbangJarak.s3,
              crossAxisSpacing: AmbangJarak.s3,
              childAspectRatio: 2.1,
              children: [
                _Ubin(ikon: Icons.edit_note, warna: p.biru, nilai: '$terjawab', label: l10n.statTotalSoal),
                _Ubin(ikon: Icons.track_changes, warna: p.utama, nilai: '${_persen(akurasi)}%', label: l10n.statAkurasi),
                _Ubin(ikon: Icons.task_alt, warna: p.utama, nilai: '${d.jumlahSesi}', label: l10n.statSesi),
                _Ubin(
                  ikon: Icons.local_fire_department,
                  warna: p.api,
                  nilai: hariAktif == null ? '-' : '$hariAktif',
                  label: l10n.statHariAktif,
                ),
              ],
            ),
            judul(l10n.statPerSubtes),
            for (final e in d.subtes.entries) _BatangSubtes(s: e.key, t: e.value),
            judul(l10n.statistikTren),
            Semantics(
              label: l10n.statistikTrenDeskripsi(d.tren.length),
              child: ExcludeSemantics(
                child: Container(
                  height: 140,
                  padding: const EdgeInsets.all(AmbangJarak.s3),
                  decoration: BoxDecoration(
                    border: Border.all(color: p.garis, width: AmbangGaris.tebal),
                    borderRadius: BorderRadius.circular(AmbangRadius.kartu),
                  ),
                  child: CustomPaint(
                    size: Size.infinite,
                    painter: _PainterTren(
                      nilai: [for (final t in d.tren) t.akurasi],
                      garis: p.utama,
                      sumbu: p.garis,
                    ),
                  ),
                ),
              ),
            ),
            judul(l10n.statTopikLemah),
            if (lemah.isEmpty)
              Text(l10n.statistikTerlemahKosong, style: tema.bodyMedium)
            else
              for (final t in lemah) _BarisTopik(t: t, aksi: true),
            if (kuat.isNotEmpty) ...[
              judul(l10n.statTopikKuat),
              for (final t in kuat) _BarisTopik(t: t, aksi: false),
            ],
            judul(l10n.statistikPerTopik),
            for (final t in d.topik) _BarisTopik(t: t, aksi: false),
          ],
        ),
      ),
    );
  }
}

class _Ubin extends StatelessWidget {
  const _Ubin({required this.ikon, required this.warna, required this.nilai, required this.label});

  final IconData ikon;
  final Color warna;
  final String nilai;
  final String label;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context).textTheme;
    final p = context.palet;
    return Container(
      padding: const EdgeInsets.all(AmbangJarak.s3),
      decoration: BoxDecoration(
        border: Border.all(color: p.garis, width: AmbangGaris.tebal),
        borderRadius: BorderRadius.circular(AmbangRadius.kartu),
      ),
      child: Row(
        children: [
          Icon(ikon, color: warna, size: 28),
          const SizedBox(width: AmbangJarak.s2),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nilai, style: tema.titleLarge),
                Text(label, style: tema.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BatangSubtes extends StatelessWidget {
  const _BatangSubtes({required this.s, required this.t});

  final Subtes s;
  final StatTopik t;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tema = Theme.of(context).textTheme;
    final p = context.palet;
    return Padding(
      padding: const EdgeInsets.only(bottom: AmbangJarak.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(s.kode, style: tema.titleMedium),
              const Spacer(),
              Text(
                l10n.statistikRingkasSubtes(_persen(t.akurasi), t.jumlah),
                style: context.teksAmbang.angka.copyWith(fontSize: 14),
              ),
            ],
          ),
          const SizedBox(height: AmbangJarak.s1),
          ClipRRect(
            borderRadius: BorderRadius.circular(AmbangRadius.input),
            child: LinearProgressIndicator(
              value: t.akurasi.clamp(0.0, 1.0),
              color: t.akurasi >= 0.6 ? p.terjawab : p.gugur,
              backgroundColor: p.garis,
            ),
          ),
        ],
      ),
    );
  }
}

class _BarisTopik extends ConsumerWidget {
  const _BarisTopik({required this.t, required this.aksi});

  final StatTopik t;
  final bool aksi;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tema = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AmbangJarak.s3),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${t.subtes.kode} · ${namaTopik(t.topik)}', style: tema.titleSmall),
                Text(
                  l10n.statistikRingkasTopik(
                      _persen(t.akurasi), t.jumlah, t.rataDetik.round()),
                  style: tema.bodySmall,
                ),
              ],
            ),
          ),
          if (aksi)
            TextButton(
              onPressed: () => mulaiLatihanTopik(context, ref, t.topik),
              child: Text(l10n.tombolLatih),
            ),
        ],
      ),
    );
  }
}

/// Garis tren akurasi 0..100%. Satu titik digambar sebagai titik.
class _PainterTren extends CustomPainter {
  _PainterTren({required this.nilai, required this.garis, required this.sumbu});

  final List<double> nilai;
  final Color garis;
  final Color sumbu;

  @override
  void paint(Canvas canvas, Size size) {
    final alas = Paint()
      ..color = sumbu
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, size.height), Offset(size.width, size.height), alas);
    canvas.drawLine(Offset(0, size.height / 2), Offset(size.width, size.height / 2), alas);
    if (nilai.isEmpty) return;

    Offset titik(int i) {
      final x = nilai.length == 1 ? size.width / 2 : size.width * i / (nilai.length - 1);
      return Offset(x, size.height * (1 - nilai[i].clamp(0.0, 1.0)));
    }

    final kuas = Paint()
      ..color = garis
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;
    final jalur = Path()..moveTo(titik(0).dx, titik(0).dy);
    for (var i = 1; i < nilai.length; i++) {
      jalur.lineTo(titik(i).dx, titik(i).dy);
    }
    canvas.drawPath(jalur, kuas);
    final isi = Paint()..color = garis;
    for (var i = 0; i < nilai.length; i++) {
      canvas.drawCircle(titik(i), 3.5, isi);
    }
  }

  @override
  bool shouldRepaint(_PainterTren o) =>
      o.nilai != nilai || o.garis != garis || o.sumbu != sumbu;
}
