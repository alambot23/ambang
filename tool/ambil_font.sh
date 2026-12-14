#!/usr/bin/env bash
# Mengunduh font (SIL Open Font License) ke packages/core/assets/fonts.
# Wajib dijalankan sekali sebelum `flutter test`/`flutter run`, karena pubspec
# mendeklarasikan file ini. CI menjalankannya otomatis.
set -euo pipefail

TUJUAN="$(cd "$(dirname "$0")/.." && pwd)/packages/core/assets/fonts"
DASAR="https://raw.githubusercontent.com/google/fonts/main/ofl"
mkdir -p "$TUJUAN"

ambil() {
  local url="$1" nama="$2"
  if [ -s "$TUJUAN/$nama" ]; then
    echo "sudah ada: $nama"
    return
  fi
  echo "mengunduh: $nama"
  curl -fsSL "$url" -o "$TUJUAN/$nama"
}

ambil "$DASAR/plusjakartasans/PlusJakartaSans%5Bwght%5D.ttf" PlusJakartaSans-Variable.ttf
ambil "$DASAR/plusjakartasans/OFL.txt" OFL-PlusJakartaSans.txt
ambil "$DASAR/sourceserif4/SourceSerif4%5Bopsz,wght%5D.ttf" SourceSerif4-Variable.ttf
ambil "$DASAR/sourceserif4/OFL.txt" OFL-SourceSerif4.txt
