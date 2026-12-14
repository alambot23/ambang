import 'package:ambang_core/ambang_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/gen/app_localizations.dart';
import '../../core/providers.dart';
import '../../core/ui/api_streak.dart';
import '../../core/ui/logo_ambang.dart';
import '../habit/kebiasaan_page.dart';
import '../habit/kebiasaan_repository.dart';
import 'paket_repository.dart';

class DataBeranda {
  const DataBeranda({required this.paket, required this.otomatis});

  final List<PaketItem> paket;

  /// Jumlah sesi yang dikumpulkan otomatis karena waktunya habis saat
  /// aplikasi tertutup.
  final int otomatis;
}

/// Menutup sesi yang sudah kedaluwarsa lebih dulu, baru memuat daftar.
final berandaProvider = FutureProvider.autoDispose<DataBeranda>((ref) async {
  final uid = ref.watch(uidProvider);
  if (uid == null) return const DataBeranda(paket: [], otomatis: 0);
  final otomatis = await ref.read(ujianRepositoryProvider).kumpulkanKedaluwarsa(uid);
  final paket = await ref.read(paketRepositoryProvider).daftar(uid);
  return DataBeranda(paket: paket, otomatis: otomatis);
});

/// Memulai (atau melanjutkan) latihan cepat: soal acak, langsung dibahas.
Future<void> mulaiLatihanCepat(BuildContext context, WidgetRef ref) async {
  final uid = ref.read(uidProvider);
  if (uid == null) return;
  final router = GoRouter.of(context);
  final pesan = ScaffoldMessenger.of(context);
  final galat = AppLocalizations.of(context).galatMemulai;
  try {
    final id = await ref
        .read(ujianRepositoryProvider)
        .mulai(userId: uid, paketId: 'acak.cepat', mode: 'latihan');
    router.go('/ujian/$id');
  } catch (_) {
    pesan.showSnackBar(SnackBar(content: Text(galat)));
  }
}

class BerandaPage extends ConsumerStatefulWidget {
  const BerandaPage({super.key});

  @override
  ConsumerState<BerandaPage> createState() => _BerandaPageState();
}

class _BerandaPageState extends ConsumerState<BerandaPage> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(berandaProvider);
    final r = ref.watch(ringkasanProvider).valueOrNull;

    return Scaffold(
      body: SafeArea(
        child: async.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text(l10n.galatMemuat)),
          data: (d) => _bangun(context, d, r),
        ),
      ),
    );
  }

  Widget _bangun(BuildContext context, DataBeranda d, RingkasanKebiasaan? r) {
    final l10n = AppLocalizations.of(context);
    final tema = Theme.of(context).textTheme;
    final p = context.palet;
    final nama = r?.profil.nama.trim() ?? '';
    final penuh = d.paket.where((x) => x.paket.jenis == 'simulasi_penuh').toList();
    final lain = d.paket.where((x) => x.paket.jenis != 'simulasi_penuh').toList();
    const celah = AmbangJarak.s3;

    Future<void> buka(PaketItem x) async {
      await context.push('/paket/${x.paket.id}');
      ref.invalidate(berandaProvider);
      ref.invalidate(ringkasanProvider);
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView(
          padding: const EdgeInsets.all(AmbangJarak.s4),
          children: [
            Row(
              children: [
                const LogoAmbang(ukuran: 44),
                const SizedBox(width: AmbangJarak.s3),
                Expanded(
                  child: Text(
                    nama.isEmpty ? l10n.sapaanTanpaNama : l10n.sapaan(nama),
                    style: tema.headlineMedium,
                  ),
                ),
                if (r != null) LencanaApi(r: r),
              ],
            ),
            const SizedBox(height: AmbangJarak.s3),
            if (d.otomatis > 0)
              Container(
                margin: const EdgeInsets.only(bottom: celah),
                padding: const EdgeInsets.all(AmbangJarak.s3),
                decoration: BoxDecoration(
                  border: Border.all(color: p.penanda, width: AmbangGaris.tebal),
                  borderRadius: BorderRadius.circular(AmbangRadius.kartu),
                ),
                child: Text(l10n.waktuHabis, style: tema.bodyLarge),
              ),
            if (r != null) ...[
              KartuApi(r: r),
              const SizedBox(height: celah),
            ],
            // Baris bento: latihan cepat (besar) di kiri, target dan ujian di kanan.
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 5,
                    child: _Ubin(
                      latar: p.utamaLatar,
                      garis: p.utama,
                      onTap: () => mulaiLatihanCepat(context, ref),
                      anak: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.bolt, size: 32, color: p.utama),
                          const SizedBox(height: AmbangJarak.s2),
                          Text(l10n.latihanCepat, style: tema.titleLarge),
                          const SizedBox(height: AmbangJarak.s1),
                          Text(l10n.latihanCepatKet, style: tema.bodySmall),
                          const Spacer(),
                          const SizedBox(height: AmbangJarak.s3),
                          Text(l10n.latihanCepatMulai,
                              style: tema.labelLarge?.copyWith(color: p.utama)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: celah),
                  Expanded(
                    flex: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: _UbinTarget(r: r)),
                        const SizedBox(height: celah),
                        Expanded(child: _UbinUjian(r: r)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (r?.soalHarian != null) ...[
              const SizedBox(height: celah),
              _UbinHarian(
                r: r!,
                onTap: () async {
                  await context.push('/harian');
                  ref.invalidate(ringkasanProvider);
                },
              ),
            ],
            const SizedBox(height: AmbangJarak.s6),
            Text(l10n.paketSection, style: tema.titleLarge),
            const SizedBox(height: celah),
            if (d.paket.isEmpty)
              Padding(
                padding: const EdgeInsets.all(AmbangJarak.s6),
                child: Text(l10n.paketKosong, style: tema.bodyLarge),
              ),
            for (final x in penuh) ...[
              _UbinPaket(item: x, lebar: true, onTap: () => buka(x)),
              const SizedBox(height: celah),
            ],
            LayoutBuilder(
              builder: (context, c) {
                final lebar = (c.maxWidth - celah) / 2;
                return Wrap(
                  spacing: celah,
                  runSpacing: celah,
                  children: [
                    for (final x in lain)
                      SizedBox(
                        width: lebar,
                        child: _UbinPaket(item: x, lebar: false, onTap: () => buka(x)),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Wadah dasar ubin bento: sudut membulat, garis tipis, bisa diketuk.
class _Ubin extends StatelessWidget {
  const _Ubin({required this.anak, this.latar, this.garis, this.onTap});

  final Widget anak;
  final Color? latar;
  final Color? garis;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palet;
    return Material(
      color: latar ?? p.permukaan,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AmbangRadius.kartu),
        side: BorderSide(color: garis ?? p.garis, width: AmbangGaris.tebal),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AmbangRadius.kartu),
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.all(AmbangJarak.s4), child: anak),
      ),
    );
  }
}

class _UbinTarget extends StatelessWidget {
  const _UbinTarget({required this.r});

  final RingkasanKebiasaan? r;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tema = Theme.of(context).textTheme;
    final p = context.palet;
    final n = r?.soalHariIni ?? 0;
    final target = r?.profil.targetHarian ?? 10;
    return _Ubin(
      anak: Row(
        children: [
          SizedBox(
            width: 44,
            height: 44,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: (n / target).clamp(0.0, 1.0),
                  strokeWidth: 5,
                  color: n >= target ? p.terjawab : p.api,
                  backgroundColor: p.garis,
                ),
                Icon(
                  n >= target ? Icons.check : Icons.flag_outlined,
                  size: 18,
                  color: p.tintaPudar,
                ),
              ],
            ),
          ),
          const SizedBox(width: AmbangJarak.s3),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$n/$target', style: tema.titleMedium),
                Text(l10n.targetJudul, style: tema.bodySmall, maxLines: 2),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _UbinUjian extends StatelessWidget {
  const _UbinUjian({required this.r});

  final RingkasanKebiasaan? r;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tema = Theme.of(context).textTheme;
    final p = context.palet;
    final hm = r?.hariMenuju;
    final ada = hm != null && hm >= 0;
    return _Ubin(
      onTap: ada ? null : () => context.go('/profil'),
      anak: Row(
        children: [
          Icon(Icons.event, color: p.biru, size: 32),
          const SizedBox(width: AmbangJarak.s3),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ada ? (hm == 0 ? l10n.ujianHariIniSingkat : l10n.hariLagiSingkat(hm)) : '-',
                  style: tema.titleMedium,
                ),
                Text(
                  ada ? l10n.profilTanggalUjian : l10n.aturTanggalUjian,
                  style: tema.bodySmall,
                  maxLines: 2,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _UbinHarian extends StatelessWidget {
  const _UbinHarian({required this.r, required this.onTap});

  final RingkasanKebiasaan r;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tema = Theme.of(context).textTheme;
    final p = context.palet;
    final selesai = r.soalHarian!.labelDijawab != null;
    return _Ubin(
      onTap: onTap,
      anak: Row(
        children: [
          Icon(selesai ? Icons.task_alt : Icons.today, color: selesai ? p.terjawab : p.biru, size: 32),
          const SizedBox(width: AmbangJarak.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.soalHarianKartu, style: tema.titleMedium),
                Text(
                  selesai ? l10n.soalHarianKartuSudah : l10n.soalHarianKartuBelum,
                  style: tema.bodySmall,
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right),
        ],
      ),
    );
  }
}

class _UbinPaket extends StatelessWidget {
  const _UbinPaket({required this.item, required this.lebar, required this.onTap});

  final PaketItem item;
  final bool lebar;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tema = Theme.of(context).textTheme;
    final p = context.palet;
    final berjalan = item.aktif != null;
    final status = berjalan
        ? l10n.statusBerjalan
        : item.jumlahSelesai > 0
            ? l10n.statusSelesaiKali(item.jumlahSelesai)
            : l10n.statusBelumDikerjakan;
    final ikon = item.paket.jenis == 'simulasi_penuh' ? Icons.assignment_outlined : Icons.menu_book_outlined;

    return _Ubin(
      garis: berjalan ? p.api : null,
      onTap: onTap,
      anak: lebar
          ? Row(
              children: [
                CircleAvatar(backgroundColor: p.utamaLatar, child: Icon(ikon, color: p.utama)),
                const SizedBox(width: AmbangJarak.s3),
                Expanded(child: _isi(tema, l10n, status, berjalan, p)),
                const Icon(Icons.chevron_right),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(backgroundColor: p.utamaLatar, child: Icon(ikon, color: p.utama)),
                const SizedBox(height: AmbangJarak.s3),
                _isi(tema, l10n, status, berjalan, p),
              ],
            ),
    );
  }

  Widget _isi(TextTheme tema, AppLocalizations l10n, String status, bool berjalan, AmbangPalet p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(item.paket.judul, style: tema.titleMedium),
        const SizedBox(height: AmbangJarak.s1),
        Text(l10n.infoPaket(item.jumlahSoal, item.durasiMenit), style: tema.bodySmall),
        Text(status, style: tema.bodySmall?.copyWith(color: berjalan ? p.utama : null)),
      ],
    );
  }
}
