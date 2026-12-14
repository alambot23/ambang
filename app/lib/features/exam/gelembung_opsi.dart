import 'package:ambang_core/ambang_core.dart';
import 'package:flutter/material.dart';

import '../../core/l10n/gen/app_localizations.dart';

/// Hasil penilaian opsi pada mode latihan, setelah soal dijawab.
enum PenilaianOpsi { tidakAda, benar, salah }

/// Gelembung jawaban bergaya lembar jawaban komputer: kosong = hanya garis,
/// dipilih = terisi penuh. Seluruh baris bisa disentuh, tinggi minimal 48 dp.
class GelembungOpsi extends StatelessWidget {
  const GelembungOpsi({
    super.key,
    required this.label,
    required this.teks,
    required this.dipilih,
    required this.onTap,
    this.penilaian = PenilaianOpsi.tidakAda,
    this.catatan,
  });

  final String label;
  final String teks;
  final bool dipilih;
  final VoidCallback? onTap;
  final PenilaianOpsi penilaian;

  /// Teks kecil di bawah opsi, misalnya bobot TKP pada mode latihan.
  final String? catatan;

  static const double diameter = 28;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palet;
    final tema = Theme.of(context).textTheme;

    final warnaGaris = switch (penilaian) {
      PenilaianOpsi.benar => p.terjawab,
      PenilaianOpsi.salah => p.gugur,
      PenilaianOpsi.tidakAda => dipilih ? p.utama : p.tintaPudar, // A-06
    };

    return Semantics(
      button: true,
      selected: dipilih,
      label: l10n.opsiSemantik(label, dipilih ? 'dipilih' : 'belum'),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AmbangRadius.input),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AmbangJarak.areaSentuhMin),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              vertical: AmbangJarak.s2,
              horizontal: AmbangJarak.s1,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: diameter,
                  height: diameter,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: dipilih ? p.utama : null,
                    border: Border.all(color: warnaGaris, width: AmbangGaris.tebal),
                  ),
                ),
                const SizedBox(width: AmbangJarak.s3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text('$label. $teks', style: context.teksAmbang.soal),
                      ),
                      if (catatan != null)
                        Padding(
                          padding: const EdgeInsets.only(top: AmbangJarak.s1),
                          child: Text(catatan!, style: tema.bodySmall),
                        ),
                    ],
                  ),
                ),
                if (penilaian != PenilaianOpsi.tidakAda)
                  Padding(
                    padding: const EdgeInsets.only(left: AmbangJarak.s2),
                    // Ikon menyertai warna agar status tidak hanya bergantung warna.
                    child: Icon(
                      penilaian == PenilaianOpsi.benar ? Icons.check_circle : Icons.cancel,
                      color: warnaGaris,
                      size: 24,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
