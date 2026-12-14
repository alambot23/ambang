import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/habit/kebiasaan_page.dart';
import '../../features/habit/kebiasaan_repository.dart';
import '../l10n/gen/app_localizations.dart';
import '../providers.dart';
import 'pengingat_service.dart';

final pengingatServiceProvider = Provider((ref) => PengingatService());

/// Menyusun ulang notifikasi sesuai pengaturan dan kondisi streak hari ini.
Future<void> terapkanPengingat(WidgetRef ref, AppLocalizations l10n, RingkasanKebiasaan r) async {
  final uid = ref.read(uidProvider);
  if (uid == null) return;
  final p = await ref.read(kebiasaanRepositoryProvider).pengingat(uid);
  await ref.read(pengingatServiceProvider).atur(
        aktif: p.aktif,
        jam: p.jam,
        menit: p.menit,
        hariIniSudah: r.apiMenyala,
        streak: r.streak,
        naskah: NaskahPengingat(
          judul: l10n.notifJudul,
          apiTerancam: (n) => l10n.notifApi(n),
          umum: l10n.notifUmum,
        ),
      );
}
