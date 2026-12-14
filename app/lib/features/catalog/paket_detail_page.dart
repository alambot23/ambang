import 'package:ambang_core/ambang_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/gen/app_localizations.dart';
import '../../core/providers.dart';
import 'paket_repository.dart';

class DetailPaket {
  const DetailPaket({required this.item, required this.riwayat});

  final PaketItem item;
  final List<RiwayatItem> riwayat;
}

final detailPaketProvider =
    FutureProvider.autoDispose.family<DetailPaket?, String>((ref, id) async {
  final uid = ref.watch(uidProvider);
  if (uid == null) return null;
  final repo = ref.read(paketRepositoryProvider);
  final item = await repo.ambil(id, uid);
  if (item == null) return null;
  return DetailPaket(item: item, riwayat: await repo.riwayat(uid, paketId: id));
});

class PaketDetailPage extends ConsumerStatefulWidget {
  const PaketDetailPage({super.key, required this.paketId});

  final String paketId;

  @override
  ConsumerState<PaketDetailPage> createState() => _PaketDetailPageState();
}

class _PaketDetailPageState extends ConsumerState<PaketDetailPage> {
  String _mode = 'simulasi';
  bool _memulai = false;

  Future<void> _mulai(String paketId) async {
    final uid = ref.read(uidProvider);
    if (uid == null || _memulai) return;
    setState(() => _memulai = true);
    try {
      final id = await ref
          .read(ujianRepositoryProvider)
          .mulai(userId: uid, paketId: paketId, mode: _mode);
      if (mounted) context.go('/ujian/$id');
    } catch (_) {
      if (mounted) {
        setState(() => _memulai = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).galatMemulai)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(detailPaketProvider(widget.paketId));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.detailPaketJudul)),
      body: SafeArea(
        child: async.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text(l10n.galatMemuat)),
          data: (d) => d == null
              ? Center(child: Text(l10n.galatMemuat))
              : _bangun(context, d),
        ),
      ),
    );
  }

  Widget _bangun(BuildContext context, DetailPaket d) {
    final l10n = AppLocalizations.of(context);
    final tema = Theme.of(context).textTheme;
    final p = context.palet;
    final x = d.item;
    final aktif = x.aktif;
    final penuh = x.paket.jenis == 'simulasi_penuh';
    final mode = aktif?.mode ?? _mode;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView(
          padding: const EdgeInsets.all(AmbangJarak.s4),
          children: [
            Text(x.paket.judul, style: tema.headlineMedium),
            const SizedBox(height: AmbangJarak.s2),
            Text(l10n.infoPaket(x.jumlahSoal, x.durasiMenit), style: tema.bodyLarge),
            if (penuh) ...[
              const SizedBox(height: AmbangJarak.s4),
              Text(l10n.ambangJudul, style: tema.titleMedium),
              const SizedBox(height: AmbangJarak.s1),
              Text(
                l10n.ambangIsi(x.config.pgTwk, x.config.pgTiu, x.config.pgTkp),
                style: tema.bodyLarge,
              ),
              if (x.config.sumber != null)
                Padding(
                  padding: const EdgeInsets.only(top: AmbangJarak.s1),
                  child: Text(x.config.sumber!, style: tema.bodySmall),
                ),
            ],
            const SizedBox(height: AmbangJarak.s6),
            Text(l10n.modeJudul, style: tema.titleMedium),
            const SizedBox(height: AmbangJarak.s2),
            SegmentedButton<String>(
              segments: [
                ButtonSegment(value: 'simulasi', label: Text(l10n.modeSimulasi)),
                ButtonSegment(value: 'latihan', label: Text(l10n.modeLatihan)),
              ],
              selected: {mode},
              // Sesi yang sedang berjalan tidak boleh berganti mode.
              onSelectionChanged: aktif != null ? null : (v) => setState(() => _mode = v.first),
            ),
            const SizedBox(height: AmbangJarak.s1),
            Text(
              mode == 'simulasi' ? l10n.modeSimulasiKet : l10n.modeLatihanKet,
              style: tema.bodySmall,
            ),
            const SizedBox(height: AmbangJarak.s6),
            FilledButton(
              onPressed: _memulai ? null : () => _mulai(x.paket.id),
              child: Text(aktif != null ? l10n.tombolLanjutkan : l10n.tombolMulai),
            ),
            if (d.riwayat.isNotEmpty) ...[
              const SizedBox(height: AmbangJarak.s8),
              Text(l10n.riwayatPaketJudul, style: tema.titleMedium),
              const SizedBox(height: AmbangJarak.s2),
              for (final r in d.riwayat) ...[
                Divider(color: p.garis, height: AmbangGaris.tebal),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    DateFormat('d MMM y, HH:mm', 'id').format(
                      DateTime.fromMillisecondsSinceEpoch(r.attempt.startedAt),
                    ),
                  ),
                  trailing: Text(l10n.skorTotal(r.skor.total), style: context.teksAmbang.angka),
                  onTap: () => context.push('/hasil/${r.attempt.id}'),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
