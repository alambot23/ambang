import 'package:ambang_core/ambang_core.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../features/habit/kebiasaan_repository.dart';
import '../l10n/gen/app_localizations.dart';

/// Lencana kecil berisi api dan jumlah hari. Ketukan membuka penjelasan streak.
class LencanaApi extends StatelessWidget {
  const LencanaApi({super.key, required this.r});

  final RingkasanKebiasaan r;

  @override
  Widget build(BuildContext context) {
    final p = context.palet;
    final tema = Theme.of(context).textTheme;
    final warna = r.streak > 0 ? p.api : p.tintaPudar;
    return Semantics(
      button: true,
      label: AppLocalizations.of(context).apiInfoJudul,
      child: InkWell(
        borderRadius: BorderRadius.circular(AmbangRadius.tombol),
        onTap: () => tampilkanInfoApi(context, r),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AmbangJarak.areaSentuhMin),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AmbangJarak.s3),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.local_fire_department, color: warna, size: 28),
                const SizedBox(width: AmbangJarak.s1),
                Text('${r.streak}', style: tema.titleLarge?.copyWith(color: warna)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Baris Senin sampai Minggu: api untuk hari aktif, lingkaran kosong lainnya.
class BarisPekan extends StatelessWidget {
  const BarisPekan({super.key, required this.hari});

  final List<HariPekan> hari;

  @override
  Widget build(BuildContext context) {
    final p = context.palet;
    final tema = Theme.of(context).textTheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (final h in hari)
          Semantics(
            label: '${DateFormat.EEEE('id').format(h.tanggal)}: ${h.aktif ? 'aktif' : 'belum'}',
            excludeSemantics: true,
            child: Column(
              children: [
                Text(
                  DateFormat.E('id').format(h.tanggal).substring(0, 1).toUpperCase(),
                  style: tema.labelSmall?.copyWith(
                    color: h.hariIni ? p.utama : p.tintaPudar,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AmbangJarak.s1),
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: h.aktif ? p.apiLatar : null,
                    border: Border.all(
                      color: h.aktif
                          ? p.api
                          : h.hariIni
                              ? p.utama
                              : p.garis,
                      width: AmbangGaris.tebal,
                    ),
                  ),
                  child: h.aktif
                      ? Icon(Icons.local_fire_department, color: p.api, size: 22)
                      : h.depan
                          ? null
                          : Icon(Icons.remove, color: p.garis, size: 16),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Kartu utama di beranda: angka streak, baris pekan, dan target harian.
class KartuApi extends StatelessWidget {
  const KartuApi({super.key, required this.r});

  final RingkasanKebiasaan r;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tema = Theme.of(context).textTheme;
    final p = context.palet;
    final menyala = r.apiMenyala;
    final porsi = (r.soalHariIni / r.profil.targetHarian).clamp(0.0, 1.0);

    return Material(
      color: menyala ? p.apiLatar : p.permukaan,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AmbangRadius.kartu),
        side: BorderSide(color: menyala ? p.api : p.garis, width: AmbangGaris.tebal),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AmbangRadius.kartu),
        onTap: () => tampilkanInfoApi(context, r),
        child: Padding(
          padding: const EdgeInsets.all(AmbangJarak.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.local_fire_department,
                      size: 48, color: r.streak > 0 ? p.api : p.tintaPudar),
                  const SizedBox(width: AmbangJarak.s3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.apiHari(r.streak), style: tema.headlineMedium),
                        Text(l10n.apiSatuan, style: tema.bodyMedium),
                      ],
                    ),
                  ),
                  Icon(Icons.info_outline, color: p.tintaPudar),
                ],
              ),
              const SizedBox(height: AmbangJarak.s2),
              Text(menyala ? l10n.apiMenyala : l10n.apiBelum, style: tema.bodyMedium),
              const SizedBox(height: AmbangJarak.s4),
              BarisPekan(hari: pekanIni(r.hariAktif, DateTime.now())),
              const SizedBox(height: AmbangJarak.s4),
              Row(
                children: [
                  Expanded(child: Text(l10n.targetJudul, style: tema.titleSmall)),
                  Text(l10n.targetKet(r.soalHariIni, r.profil.targetHarian), style: tema.bodyMedium),
                ],
              ),
              const SizedBox(height: AmbangJarak.s2),
              ClipRRect(
                borderRadius: BorderRadius.circular(AmbangRadius.input),
                child: LinearProgressIndicator(
                  value: porsi,
                  color: r.targetTercapai ? p.terjawab : p.api,
                  backgroundColor: p.garis,
                ),
              ),
              if (r.targetTercapai)
                Padding(
                  padding: const EdgeInsets.only(top: AmbangJarak.s2),
                  child: Text(l10n.targetTercapaiKet, style: tema.bodySmall),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Penjelasan streak dalam satu ketukan.
Future<void> tampilkanInfoApi(BuildContext context, RingkasanKebiasaan r) {
  final l10n = AppLocalizations.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) {
      final tema = Theme.of(ctx).textTheme;
      final p = ctx.palet;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AmbangJarak.s6, 0, AmbangJarak.s6, AmbangJarak.s6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.local_fire_department,
                      size: 40, color: r.streak > 0 ? p.api : p.tintaPudar),
                  const SizedBox(width: AmbangJarak.s2),
                  Text(l10n.apiInfoJudul, style: tema.headlineMedium),
                ],
              ),
              const SizedBox(height: AmbangJarak.s4),
              Text(l10n.apiPekanJudul, style: tema.titleSmall),
              const SizedBox(height: AmbangJarak.s2),
              BarisPekan(hari: pekanIni(r.hariAktif, DateTime.now())),
              const SizedBox(height: AmbangJarak.s4),
              Text(l10n.apiRekor(r.terpanjang), style: tema.titleMedium),
              Text(l10n.apiTotal(r.hariAktif.length), style: tema.bodyLarge),
              const SizedBox(height: AmbangJarak.s4),
              Text(l10n.apiInfoCara, style: tema.bodyLarge),
              const SizedBox(height: AmbangJarak.s2),
              Text(l10n.apiInfoPutus, style: tema.bodyMedium),
              const SizedBox(height: AmbangJarak.s5),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(l10n.tombolTutup),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
