// Menerapkan identitas aplikasi ke folder android/ dan ios/ hasil `flutter create`:
// nama tampilan, izin INTERNET, minSdk 23, dan target iOS 13. Aman dijalankan
// berulang kali. Jalankan dari akar repo:  dart tool/terapkan_identitas.dart
import 'dart:io';

const namaTampil = 'Ambang';
const minSdk = 23;
const targetIos = '13.0';

String? _baca(String jalur) {
  final f = File(jalur);
  return f.existsSync() ? f.readAsStringSync() : null;
}

void _tulis(String jalur, String isi, String pesan) {
  File(jalur).writeAsStringSync(isi);
  stdout.writeln('ok: $pesan ($jalur)');
}

void main() {
  // --- Android: manifest
  const manifest = 'app/android/app/src/main/AndroidManifest.xml';
  var m = _baca(manifest);
  if (m == null) {
    stderr.writeln('Tidak ada $manifest. Jalankan Setup awal dulu.');
    exit(1);
  }
  m = m.replaceFirst(RegExp(r'android:label="[^"]*"'), 'android:label="$namaTampil"');
  if (!m.contains('android.permission.INTERNET')) {
    // replaceFirstMapped: replaceFirst biasa tidak menafsirkan $0 dan akan
    // menghapus tag <manifest>.
    m = m.replaceFirstMapped(
      RegExp(r'<manifest[^>]*>'),
      (x) => '${x[0]}\n    <uses-permission android:name="android.permission.INTERNET"/>',
    );
  }
  for (final izin in ['POST_NOTIFICATIONS', 'RECEIVE_BOOT_COMPLETED']) {
    if (!m!.contains('android.permission.$izin')) {
      m = m.replaceFirstMapped(
        RegExp(r'<manifest[^>]*>'),
        (x) => '${x[0]}\n    <uses-permission android:name="android.permission.$izin"/>',
      );
    }
  }
  _tulis(manifest, m!, 'nama "$namaTampil", izin INTERNET dan notifikasi');

  // --- Android: minSdk
  var sudahGradle = false;
  for (final nama in ['build.gradle.kts', 'build.gradle']) {
    final jalur = 'app/android/app/$nama';
    var g = _baca(jalur);
    if (g == null) continue;
    final kts = nama.endsWith('.kts');
    final pola = RegExp(r'minSdk(Version)?\s*=?\s*(flutter\.minSdkVersion|\d+)');
    if (pola.hasMatch(g)) {
      g = g.replaceFirst(pola, kts ? 'minSdk = $minSdk' : 'minSdkVersion $minSdk');
      _tulis(jalur, g, 'minSdk $minSdk');
      sudahGradle = true;
    }
  }
  // Pengingat memakai flutter_local_notifications yang butuh core library desugaring.
  for (final nama in ['build.gradle.kts', 'build.gradle']) {
    final jalur = 'app/android/app/$nama';
    var g = _baca(jalur);
    if (g == null || g.contains('coreLibraryDesugaring')) continue;
    final kts = nama.endsWith('.kts');
    final pola = RegExp(r'compileOptions\s*\{');
    if (!pola.hasMatch(g)) {
      stderr.writeln('PERINGATAN: compileOptions tidak ditemukan di $jalur; aktifkan desugaring manual.');
      continue;
    }
    g = g.replaceFirstMapped(
      pola,
      (x) => '${x[0]}\n        ${kts ? 'isCoreLibraryDesugaringEnabled = true' : 'coreLibraryDesugaringEnabled true'}',
    );
    const versi = '2.1.4';
    g = '${g.trimRight()}\n\ndependencies {\n    '
        '${kts ? 'coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:$versi")' : "coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:$versi'"}\n}\n';
    _tulis(jalur, g, 'core library desugaring');
  }
  if (!sudahGradle) stderr.writeln('PERINGATAN: baris minSdk tidak ditemukan; set manual ke $minSdk.');

  // --- Gradle: batasi memori (bawaan Flutter meminta heap 8 GB, terlalu besar untuk laptop biasa)
  const gp = 'app/android/gradle.properties';
  var g = _baca(gp);
  if (g != null) {
    const baris = {
      'org.gradle.jvmargs': '-Xmx2G -XX:MaxMetaspaceSize=1G -XX:ReservedCodeCacheSize=256m -XX:+HeapDumpOnOutOfMemoryError',
      'kotlin.daemon.jvmargs': '-Xmx1G',
      'org.gradle.daemon': 'false',
      'org.gradle.parallel': 'false',
    };
    baris.forEach((k, v) {
      final pola = RegExp('^${RegExp.escape(k)}=.*\\r?\$', multiLine: true);
      g = pola.hasMatch(g!) ? g!.replaceFirst(pola, '$k=$v') : '${g!.trimRight()}\n$k=$v\n';
    });
    _tulis(gp, g!, 'batas memori Gradle');
  }

  // --- iOS
  const plist = 'app/ios/Runner/Info.plist';
  var p = _baca(plist);
  if (p != null) {
    for (final kunci in ['CFBundleDisplayName', 'CFBundleName']) {
      final pola = RegExp('(<key>$kunci</key>\\s*<string>)[^<]*(</string>)');
      if (pola.hasMatch(p!)) p = p.replaceFirstMapped(pola, (x) => '${x[1]}$namaTampil${x[2]}');
    }
    _tulis(plist, p!, 'nama iOS');
  }
  const podfile = 'app/ios/Podfile';
  var pf = _baca(podfile);
  if (pf != null) {
    final pola = RegExp(r"^\s*#?\s*platform :ios, '[^']*'", multiLine: true);
    if (pola.hasMatch(pf)) {
      pf = pf.replaceFirst(pola, "platform :ios, '$targetIos'");
      _tulis(podfile, pf, 'target iOS $targetIos');
    }
  }
  stdout.writeln('Selesai.');
}
