import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Teks notifikasi, diisi dari ARB oleh pemanggil.
class NaskahPengingat {
  const NaskahPengingat({required this.judul, required this.apiTerancam, required this.umum});

  final String judul;
  final String Function(int hari) apiTerancam;
  final String umum;
}

/// Pengingat harian lokal (tanpa server). Notifikasi untuk 7 hari ke depan
/// dijadwalkan sekaligus dan disusun ulang tiap aplikasi dibuka atau pengguna
/// menjawab soal. Bila hari ini sudah menjawab, notifikasi hari ini dilewati,
/// sehingga pengingat hanya muncul untuk api yang belum dijaga.
/// Semua panggilan bersifat best-effort: kegagalan tidak mengganggu aplikasi.
class PengingatService {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _siap = false;
  bool _izinDiminta = false;

  Future<void> _init() async {
    if (_siap) return;
    tzdata.initializeTimeZones();
    // Zona waktu perangkat dicari dari selisih UTC agar tidak perlu paket tambahan.
    final selisih = DateTime.now().timeZoneOffset;
    tz.Location? pilih;
    for (final nama in const ['Asia/Jakarta', 'Asia/Makassar', 'Asia/Jayapura']) {
      final lok = tz.getLocation(nama);
      if (tz.TZDateTime.now(lok).timeZoneOffset == selisih) {
        pilih = lok;
        break;
      }
    }
    if (pilih == null) {
      for (final lok in tz.timeZoneDatabase.locations.values) {
        if (tz.TZDateTime.now(lok).timeZoneOffset == selisih) {
          pilih = lok;
          break;
        }
      }
    }
    tz.setLocalLocation(pilih ?? tz.UTC);
    await _plugin.initialize(const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    ));
    _siap = true;
  }

  Future<void> _mintaIzin() async {
    if (_izinDiminta) return;
    _izinDiminta = true;
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  int _idHari(tz.TZDateTime t) => t.year * 10000 + t.month * 100 + t.day;

  /// Menyusun ulang jadwal. [hariIniSudah]: sudah ada jawaban hari ini.
  Future<void> atur({
    required bool aktif,
    required int jam,
    required int menit,
    required bool hariIniSudah,
    required int streak,
    required NaskahPengingat naskah,
  }) async {
    try {
      await _init();
      await _plugin.cancelAll();
      if (!aktif) return;
      await _mintaIzin();

      final sekarang = tz.TZDateTime.now(tz.local);
      for (var i = 0; i < 7; i++) {
        final hari = sekarang.add(Duration(days: i));
        final waktu = tz.TZDateTime(tz.local, hari.year, hari.month, hari.day, jam, menit);
        if (!waktu.isAfter(sekarang)) continue;
        if (i == 0 && hariIniSudah) continue;
        final isi = (i == 0 && streak > 0) ? naskah.apiTerancam(streak) : naskah.umum;
        await _plugin.zonedSchedule(
          _idHari(waktu),
          naskah.judul,
          isi,
          waktu,
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'pengingat_api',
              'Pengingat belajar',
              channelDescription: 'Pengingat harian untuk menjaga api belajar',
              importance: Importance.defaultImportance,
              priority: Priority.defaultPriority,
            ),
            iOS: DarwinNotificationDetails(),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      }
    } catch (e) {
      debugPrint('Pengingat gagal diatur: $e');
    }
  }

  /// Dipanggil saat pengguna menjawab soal: pengingat hari ini tidak perlu lagi.
  Future<void> batalkanHariIni() async {
    try {
      await _init();
      final t = tz.TZDateTime.now(tz.local);
      await _plugin.cancel(_idHari(t));
    } catch (e) {
      debugPrint('Pengingat gagal dibatalkan: $e');
    }
  }
}
