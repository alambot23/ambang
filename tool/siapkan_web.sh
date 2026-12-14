#!/usr/bin/env bash
# Menyiapkan target Chrome (web). Sekali saja. Jalankan dari akar repo.
set -euo pipefail
cd "$(dirname "$0")/../app"
flutter config --enable-web >/dev/null
flutter create . --platforms=web --org id.ambang --project-name ambang
curl -fL -o web/sqlite3.wasm https://github.com/simolus3/sqlite3.dart/releases/latest/download/sqlite3.wasm
curl -fL -o web/drift_worker.js https://github.com/simolus3/drift/releases/latest/download/drift_worker.js
echo 'Selesai. Jalankan: tekan F5, pilih "Ambang (Chrome)".'
