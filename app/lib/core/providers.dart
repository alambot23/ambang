import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/admin/bank_soal_repository.dart';
import '../features/admin/laporan_repository.dart';
import '../features/auth/auth_repository.dart';
import '../features/backup/cadangan_repository.dart';
import '../features/catalog/paket_repository.dart';
import '../features/exam/ujian_repository.dart';
import 'config/app_config.dart';
import 'db/app_database.dart';

/// Diisi di main() lewat ProviderScope.overrides.
final databaseProvider = Provider<AppDatabase>((ref) => throw UnimplementedError());
final firebaseSiapProvider = Provider<bool>((ref) => false);

/// Alasan Firebase gagal dimulai (null bila siap); ditampilkan di layar masuk.
final galatFirebaseProvider = Provider<String?>((ref) => null);

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return ref.watch(firebaseSiapProvider) ? FirebaseAuthRepository() : TamuAuthRepository();
});

/// Akun saat ini; nilai pertama langsung dari saatIni agar router tidak
/// berkedip ke layar masuk.
final akunProvider = StreamProvider<AkunPengguna?>((ref) async* {
  final repo = ref.watch(authRepositoryProvider);
  yield repo.saatIni;
  yield* repo.perubahan;
});

/// uid pemilik data, atau null bila belum masuk.
final uidProvider = Provider<String?>((ref) => ref.watch(akunProvider).valueOrNull?.uid);

final adminProvider = Provider<bool>((ref) {
  final akun = ref.watch(akunProvider).valueOrNull;
  return akun != null && AppConfig.adalahAdmin(akun.tamu ? 'tamu' : akun.email); // ADMIN_EMAILS=tamu: admin untuk akun tamu
});

final bankSoalRepositoryProvider =
    Provider((ref) => BankSoalRepository(ref.watch(databaseProvider)));
final paketRepositoryProvider =
    Provider((ref) => PaketRepository(ref.watch(databaseProvider)));
final ujianRepositoryProvider =
    Provider((ref) => UjianRepository(ref.watch(databaseProvider)));
final laporanRepositoryProvider =
    Provider((ref) => LaporanRepository(ref.watch(databaseProvider)));
final cadanganRepositoryProvider =
    Provider((ref) => CadanganRepository(ref.watch(databaseProvider)));
