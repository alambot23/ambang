#!/usr/bin/env bash
# Membuat APK siap pasang. Jalankan dari mana saja:  bash tool/bangun_apk.sh [--per-arsitektur] [--admin email@x]
set -euo pipefail
cd "$(dirname "$0")/.."

PER=0; ADMIN=""
while [ $# -gt 0 ]; do
  case "$1" in
    --per-arsitektur) PER=1 ;;
    --admin) ADMIN="$2"; shift ;;
    *) echo "opsi tidak dikenal: $1"; exit 1 ;;
  esac
  shift
done
command -v flutter >/dev/null || { echo "Flutter belum ada di PATH"; exit 1; }

echo "== 1/6 Font";                 bash tool/ambil_font.sh
echo "== 2/6 Folder platform"
[ -d app/android ] || (cd app && flutter create . --platforms=android,ios --org id.ambang --project-name ambang)
echo "== 3/6 Paket, lokalisasi, kode Drift"
(cd packages/core && flutter pub get)
(cd app && flutter pub get && flutter gen-l10n && dart run build_runner build --delete-conflicting-outputs)
echo "== 4/6 Identitas dan ikon"
dart tool/terapkan_identitas.dart
(cd app && dart run flutter_launcher_icons)
echo "== 5/6 Build APK rilis"
ARGS=(build apk --release)
[ "$PER" = 1 ] && ARGS+=(--split-per-abi)
[ -n "$ADMIN" ] && ARGS+=("--dart-define=ADMIN_EMAILS=$ADMIN")
(cd app && flutter "${ARGS[@]}")
echo "== 6/6 Salin hasil"
mkdir -p hasil
VERSI=$(grep -E '^version:' app/pubspec.yaml | sed -E 's/version:\s*([^+]+).*/\1/')
for f in app/build/app/outputs/flutter-apk/*-release.apk; do
  t="hasil/$(basename "$f" | sed "s/^app-/Ambang-$VERSI-/")"
  cp "$f" "$t"; echo "  $t"; (sha256sum "$t" 2>/dev/null || shasum -a 256 "$t")
done
echo "Selesai. Kirim berkas di folder hasil/ ke HP."
