# Menyiapkan target Chrome (web). Sekali saja. Jalankan dari akar repo:
#   powershell -ExecutionPolicy Bypass -File tool/siapkan_web.ps1
$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '..\app')

flutter config --enable-web | Out-Null
flutter create . --platforms=web --org id.ambang --project-name ambang
if ($LASTEXITCODE -ne 0) { throw 'flutter create gagal' }

# Berkas yang dibutuhkan Drift di web (https://drift.simonbinder.eu/platforms/web/)
$unduh = @(
  @{ Url = 'https://github.com/simolus3/sqlite3.dart/releases/latest/download/sqlite3.wasm'; Ke = 'web/sqlite3.wasm' },
  @{ Url = 'https://github.com/simolus3/drift/releases/latest/download/drift_worker.js'; Ke = 'web/drift_worker.js' }
)
foreach ($u in $unduh) {
  Write-Host "Unduh $($u.Ke)"
  Invoke-WebRequest -Uri $u.Url -OutFile $u.Ke
}
Write-Host 'Selesai. Jalankan: tekan F5, pilih "Ambang (Chrome)".'
