import 'package:ambang_core/ambang_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/app_database.dart';
import '../../core/l10n/gen/app_localizations.dart';
import '../../core/providers.dart';
import '../admin/laporan_repository.dart';
import '../exam/ujian_repository.dart';

final pembahasanProvider = FutureProvider.autoDispose.family<MuatanUjian, String>(
  (ref, id) => ref.watch(ujianRepositoryProvider).muat(id),
);

enum FilterPembahasan { semua, salah, kosong, ragu }

class PembahasanPage extends ConsumerStatefulWidget {
  const PembahasanPage({super.key, required this.attemptId});

  final String attemptId;

  @override
  ConsumerState<PembahasanPage> createState() => _PembahasanPageState();
}

class _PembahasanPageState extends ConsumerState<PembahasanPage> {
  FilterPembahasan _filter = FilterPembahasan.semua;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(pembahasanProvider(widget.attemptId));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.pembahasanJudul)),
      body: SafeArea(
        child: async.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text(l10n.galatMemuat)),
          data: (m) => _bangun(context, m),
        ),
      ),
    );
  }

  /// Nomor asli soal dipertahankan: filter hanya menyaring tampilan (F-405).
  bool _lolos(MuatanUjian m, SoalUjian item) {
    final a = m.jawaban[item.soal.id];
    final terjawab = a?.label != null;
    return switch (_filter) {
      FilterPembahasan.semua => true,
      FilterPembahasan.kosong => !terjawab,
      FilterPembahasan.ragu => a?.ragu ?? false,
      // Salah = terjawab tetapi bukan opsi berbobot tertinggi (TKP: tidak 5).
      FilterPembahasan.salah => terjawab && a!.label != item.labelTerbaik,
    };
  }

  Widget _bangun(BuildContext context, MuatanUjian m) {
    final l10n = AppLocalizations.of(context);
    final p = context.palet;

    final tampil = [
      for (var i = 0; i < m.soal.length; i++)
        if (_lolos(m, m.soal[i])) i,
    ];

    final nama = {
      FilterPembahasan.semua: l10n.filterSemua,
      FilterPembahasan.salah: l10n.filterSalah,
      FilterPembahasan.kosong: l10n.filterKosong,
      FilterPembahasan.ragu: l10n.filterRagu,
    };

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView(
          padding: const EdgeInsets.all(AmbangJarak.s4),
          children: [
            Wrap(
              spacing: AmbangJarak.s2,
              runSpacing: AmbangJarak.s2,
              children: [
                for (final f in FilterPembahasan.values)
                  ChoiceChip(
                    label: Text(nama[f]!),
                    selected: _filter == f,
                    onSelected: (_) => setState(() => _filter = f),
                  ),
              ],
            ),
            const SizedBox(height: AmbangJarak.s4),
            if (tampil.isEmpty)
              Padding(
                padding: const EdgeInsets.all(AmbangJarak.s6),
                child: Text(l10n.pembahasanKosong, style: Theme.of(context).textTheme.bodyLarge),
              ),
            for (final i in tampil) ...[
              _SoalPembahasan(nomor: i + 1, item: m.soal[i], jawaban: m.jawaban[m.soal[i].soal.id]),
              Divider(color: p.garis, height: AmbangJarak.s8),
            ],
          ],
        ),
      ),
    );
  }
}

class _SoalPembahasan extends ConsumerWidget {
  const _SoalPembahasan({required this.nomor, required this.item, required this.jawaban});

  final int nomor;
  final SoalUjian item;
  final AnswerRow? jawaban;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tema = Theme.of(context).textTheme;
    final p = context.palet;
    final String? dipilih = jawaban?.label;
    final bool ragu = jawaban?.ragu ?? false;
    final tkp = item.subtes == Subtes.tkp;
    final kunci = item.labelTerbaik;

    final poin = dipilih == null
        ? 0
        : item.opsi.firstWhere((o) => o.label == dipilih).bobot;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AmbangJarak.s3,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(l10n.nomorSoal(nomor), style: tema.titleMedium),
            Text(item.soal.subtes, style: tema.bodySmall),
            Text(l10n.poinSoal(poin), style: tema.bodySmall),
            if (ragu) Icon(Icons.flag, size: 16, color: p.tinta, semanticLabel: l10n.statusRagu),
          ],
        ),
        const SizedBox(height: AmbangJarak.s2),
        Text(item.soal.stem, style: context.teksAmbang.soal),
        const SizedBox(height: AmbangJarak.s3),
        for (final o in item.opsi)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AmbangJarak.s1),
            child: _BarisOpsi(
              label: o.label,
              teks: o.teks,
              dipilih: o.label == dipilih,
              benar: !tkp && o.label == kunci,
              bobot: tkp ? o.bobot : null,
            ),
          ),
        const SizedBox(height: AmbangJarak.s2),
        Text(
          dipilih == null ? l10n.tidakDijawab : l10n.jawabanmu(dipilih),
          style: tema.labelLarge,
        ),
        if (!tkp) Text(l10n.kunciJawaban(kunci), style: tema.labelLarge),
        const SizedBox(height: AmbangJarak.s2),
        Text(item.soal.penjelasan, style: context.teksAmbang.soal),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => _lapor(context, ref, item.soal.id),
            icon: const Icon(Icons.outlined_flag, size: 18),
            label: Text(l10n.laporSoal),
          ),
        ),
      ],
    );
  }
}

Future<void> _lapor(BuildContext context, WidgetRef ref, String idSoal) async {
  final l10n = AppLocalizations.of(context);
  final uid = ref.read(uidProvider);
  final pesan = ScaffoldMessenger.of(context);
  final hasil = await showDialog<({String alasan, String catatan})>(
    context: context,
    builder: (_) => const _DialogLapor(),
  );
  if (hasil == null || uid == null) return;
  await ref.read(laporanRepositoryProvider).kirim(
        userId: uid,
        questionId: idSoal,
        alasan: hasil.alasan,
        catatan: hasil.catatan,
      );
  pesan.showSnackBar(SnackBar(content: Text(l10n.laporTerkirim)));
}

class _DialogLapor extends StatefulWidget {
  const _DialogLapor();

  @override
  State<_DialogLapor> createState() => _DialogLaporState();
}

class _DialogLaporState extends State<_DialogLapor> {
  String _alasan = alasanLaporan.first;
  final _catatan = TextEditingController();

  @override
  void dispose() {
    _catatan.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final nama = {
      'kunci_salah': l10n.laporAlasanKunci,
      'ambigu': l10n.laporAlasanAmbigu,
      'typo': l10n.laporAlasanTypo,
      'lainnya': l10n.laporAlasanLain,
    };
    return AlertDialog(
      title: Text(l10n.laporJudul),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioGroup<String>(
              groupValue: _alasan,
              onChanged: (v) => setState(() => _alasan = v ?? _alasan),
              child: Column(
                children: [
                  for (final a in alasanLaporan)
                    RadioListTile<String>(value: a, title: Text(nama[a]!)),
                ],
              ),
            ),
            TextField(
              controller: _catatan,
              maxLines: 3,
              decoration: InputDecoration(labelText: l10n.laporCatatan),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.tombolBatal)),
        FilledButton(
          onPressed: () => Navigator.pop(context, (alasan: _alasan, catatan: _catatan.text)),
          child: Text(l10n.laporKirim),
        ),
      ],
    );
  }
}

class _BarisOpsi extends StatelessWidget {
  const _BarisOpsi({
    required this.label,
    required this.teks,
    required this.dipilih,
    required this.benar,
    this.bobot,
  });

  final String label;
  final String teks;
  final bool dipilih;
  final bool benar;
  final int? bobot;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palet;
    final tema = Theme.of(context).textTheme;

    final Color? garis = benar ? p.terjawab : (dipilih ? p.utama : null);

    return Container(
      padding: const EdgeInsets.all(AmbangJarak.s2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AmbangRadius.input),
        border: Border.all(
          color: garis ?? p.garis,
          width: garis == null ? AmbangGaris.tebal : 2,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text('$label. $teks', style: context.teksAmbang.soal)),
          if (bobot != null)
            Padding(
              padding: const EdgeInsets.only(left: AmbangJarak.s2),
              child: Text(l10n.bobotOpsi(bobot!), style: tema.labelLarge),
            ),
          if (benar)
            Padding(
              padding: const EdgeInsets.only(left: AmbangJarak.s2),
              child: Icon(Icons.check_circle, color: p.terjawab, size: 22, semanticLabel: l10n.kunciJawaban(label)),
            ),
          if (dipilih)
            Padding(
              padding: const EdgeInsets.only(left: AmbangJarak.s2),
              child: Icon(Icons.person, color: p.utama, size: 22, semanticLabel: l10n.jawabanmu(label)),
            ),
        ],
      ),
    );
  }
}
