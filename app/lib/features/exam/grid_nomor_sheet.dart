import 'package:ambang_core/ambang_core.dart';
import 'package:flutter/material.dart';

import '../../core/l10n/gen/app_localizations.dart';
import 'ujian_controller.dart';

/// Hasil lembar grid: pindah ke soal [indeks], atau kumpulkan jawaban.
sealed class AksiGrid {
  const AksiGrid();
}

class KeSoal extends AksiGrid {
  const KeSoal(this.indeks);
  final int indeks;
}

class MintaKumpul extends AksiGrid {
  const MintaKumpul();
}

Future<AksiGrid?> tampilkanGridNomor(BuildContext context, UjianState s) {
  return showModalBottomSheet<AksiGrid>(
    context: context,
    isScrollControlled: true,
    constraints: const BoxConstraints(maxWidth: 640),
    builder: (_) => _GridNomorSheet(s: s),
  );
}

class _GridNomorSheet extends StatelessWidget {
  const _GridNomorSheet({required this.s});

  final UjianState s;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tinggiMaks = MediaQuery.sizeOf(context).height * 0.85;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: tinggiMaks),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AmbangJarak.s4, 0, AmbangJarak.s4, AmbangJarak.s4,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.gridJudul, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: AmbangJarak.s3),
              const _Legenda(),
              const SizedBox(height: AmbangJarak.s4),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: s.jumlahSoal,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 5,
                  mainAxisSpacing: AmbangJarak.s2,
                  crossAxisSpacing: AmbangJarak.s2,
                  childAspectRatio: 1.15,
                ),
                itemBuilder: (context, i) => _Petak(
                  nomor: i + 1,
                  j: s.jawabanDari(s.muatan.soal[i].soal.id),
                  saatIni: i == s.indeks,
                  onTap: () => Navigator.of(context).pop(KeSoal(i)),
                ),
              ),
              const SizedBox(height: AmbangJarak.s5),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(const MintaKumpul()),
                  child: Text(l10n.tombolKumpulkan),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Petak extends StatelessWidget {
  const _Petak({
    required this.nomor,
    required this.j,
    required this.saatIni,
    required this.onTap,
  });

  final int nomor;
  final JawabanUi j;
  final bool saatIni;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palet;
    final terisi = j.terjawab;

    final status = j.ragu
        ? l10n.statusRagu
        : terisi
            ? l10n.statusTerjawab
            : l10n.statusBelum;

    return Semantics(
      button: true,
      selected: saatIni,
      label: l10n.petakSemantik(nomor, status),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AmbangRadius.input),
        child: Container(
          decoration: BoxDecoration(
            color: terisi ? p.terjawab : null,
            borderRadius: BorderRadius.circular(AmbangRadius.input),
            border: Border.all(
              // belum = garis tegas (A-06); ragu = bingkai penanda yang lebih tebal
              color: j.ragu ? p.penanda : (terisi ? p.terjawab : p.tintaPudar),
              width: j.ragu ? 3 : AmbangGaris.tebal,
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Text(
                '$nomor',
                style: context.teksAmbang.angka.copyWith(
                  fontSize: 14,
                  color: terisi ? p.kertas : p.tinta,
                ),
              ),
              if (j.ragu)
                Positioned(
                  top: 2,
                  right: 2,
                  child: Icon(Icons.flag, size: 12, color: terisi ? p.kertas : p.tinta),
                ),
              if (saatIni)
                Positioned(
                  bottom: 3,
                  child: Container(
                    width: 14,
                    height: 3,
                    color: terisi ? p.kertas : p.utama,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Legenda extends StatelessWidget {
  const _Legenda();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palet;
    final gaya = Theme.of(context).textTheme.bodySmall;

    Widget item(Widget kotak, String teks) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [kotak, const SizedBox(width: AmbangJarak.s2), Text(teks, style: gaya)],
        );

    Widget kotak(Color isi, Color garis, {double tebal = AmbangGaris.tebal, bool bendera = false}) =>
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: isi,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: garis, width: tebal),
          ),
          child: bendera ? Icon(Icons.flag, size: 12, color: p.tinta) : null,
        );

    return Wrap(
      spacing: AmbangJarak.s4,
      runSpacing: AmbangJarak.s2,
      children: [
        item(kotak(p.terjawab, p.terjawab), l10n.statusTerjawab),
        item(kotak(Colors.transparent, p.penanda, tebal: 3, bendera: true), l10n.statusRagu),
        item(kotak(Colors.transparent, p.tintaPudar), l10n.statusBelum),
      ],
    );
  }
}
