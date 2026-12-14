import 'package:ambang_core/ambang_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/gen/app_localizations.dart';
import '../../core/providers.dart';
import '../catalog/paket_repository.dart';

final riwayatProvider = FutureProvider.autoDispose<List<RiwayatItem>>((ref) async {
  final uid = ref.watch(uidProvider);
  if (uid == null) return const [];
  return ref.watch(paketRepositoryProvider).riwayat(uid);
});

/// Selisih total dengan percobaan sebelumnya pada paket yang sama (F-406).
/// [daftar] urut terbaru dulu.
int? selisihDariSebelumnya(List<RiwayatItem> daftar, int indeks) {
  final ini = daftar[indeks];
  for (var j = indeks + 1; j < daftar.length; j++) {
    if (daftar[j].paket.id == ini.paket.id) return ini.skor.total - daftar[j].skor.total;
  }
  return null;
}

String tandaSelisih(int d) => d >= 0 ? '+$d' : '−${d.abs()}';

class RiwayatPage extends ConsumerWidget {
  const RiwayatPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(riwayatProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.riwayatJudul)),
      body: SafeArea(
        child: async.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text(l10n.galatMemuat)),
          data: (daftar) {
            if (daftar.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(AmbangJarak.s6),
                  child: Text(l10n.riwayatKosong, style: Theme.of(context).textTheme.bodyLarge),
                ),
              );
            }
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: AmbangJarak.s2),
                  itemCount: daftar.length,
                  separatorBuilder: (_, __) => Divider(
                    color: context.palet.garis,
                    height: AmbangGaris.tebal,
                  ),
                  itemBuilder: (context, i) => _BarisRiwayat(
                    item: daftar[i],
                    selisih: selisihDariSebelumnya(daftar, i),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _BarisRiwayat extends StatelessWidget {
  const _BarisRiwayat({required this.item, required this.selisih});

  final RiwayatItem item;
  final int? selisih;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tema = Theme.of(context).textTheme;
    final p = context.palet;
    final penuh = item.paket.jenis == 'simulasi_penuh';
    final tanggal = DateFormat('d MMM y, HH:mm', 'id').format(
      DateTime.fromMillisecondsSinceEpoch(item.attempt.startedAt),
    );
    final maks = (item.skor.jumlahTwk + item.skor.jumlahTiu) * item.skor.poinBenar +
        item.skor.jumlahTkp * 5;

    final status = !penuh
        ? null
        : item.skor.lulusAmbang
            ? l10n.statusMemenuhi
            : l10n.statusDiBawah;

    return ListTile(
      minVerticalPadding: AmbangJarak.s3,
      title: Text(item.paket.judul, style: tema.titleMedium),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: AmbangJarak.s1),
        child: Wrap(
          spacing: AmbangJarak.s3,
          children: [
            Text(tanggal, style: tema.bodySmall),
            if (status != null)
              Text(
                status,
                style: tema.bodySmall?.copyWith(
                  color: item.skor.lulusAmbang ? p.terjawab : p.gugur,
                  fontWeight: FontWeight.w700,
                ),
              ),
            if (selisih != null) Text(l10n.selisihSebelumnya(tandaSelisih(selisih!)), style: tema.bodySmall),
          ],
        ),
      ),
      trailing: Text(
        l10n.nilaiDari(item.skor.total, maks),
        style: context.teksAmbang.angka,
      ),
      onTap: () => context.push('/hasil/${item.attempt.id}'),
    );
  }
}
