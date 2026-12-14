#!/usr/bin/env bash
# Setup awal Ambang (macOS/Linux). Jalankan dari akar repo: bash tool/setup.sh
set -euo pipefail
cd "$(dirname "$0")/.."

command -v flutter >/dev/null || { echo "Flutter belum ada di PATH."; exit 1; }

echo "== 1/6 Font"
bash tool/ambil_font.sh

echo "== 2/6 Folder platform (bila belum ada)"
[ -d app/android ] || (cd app && flutter create . --platforms=android,ios --org id.ambang --project-name ambang)

echo "== 3/6 pub get"
(cd packages/core && flutter pub get)
(cd app && flutter pub get)

echo "== 4/6 Lokalisasi"
(cd app && flutter gen-l10n)

echo "== 5/6 Kode Drift"
(cd app && dart run build_runner build --delete-conflicting-outputs)

echo "== 6/6 Test"
(cd packages/core && flutter test)
(cd app && flutter test)

echo
echo "Selesai. Jalankan aplikasi: tekan F5 di VS Code (Ambang (debug))."
