# Setup awal Ambang (Windows PowerShell). Jalankan dari akar repo:
#   powershell -ExecutionPolicy Bypass -File tool/setup.ps1
$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '..')

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
  throw 'Flutter belum ada di PATH.'
}

function Jalankan($folder, [scriptblock]$perintah) {
  Push-Location $folder
  try { & $perintah; if ($LASTEXITCODE -ne 0) { throw "Gagal di $folder" } }
  finally { Pop-Location }
}

Write-Host '== 1/6 Font'
& powershell -ExecutionPolicy Bypass -File tool/ambil_font.ps1
if ($LASTEXITCODE -ne 0) { throw 'Gagal mengambil font' }

Write-Host '== 2/6 Folder platform (bila belum ada)'
if (-not (Test-Path 'app/android')) {
  Jalankan 'app' { flutter create . --platforms=android,ios --org id.ambang --project-name ambang }
}

Write-Host '== 3/6 pub get'
Jalankan 'packages/core' { flutter pub get }
Jalankan 'app' { flutter pub get }

Write-Host '== 4/6 Lokalisasi'
Jalankan 'app' { flutter gen-l10n }

Write-Host '== 5/6 Kode Drift'
Jalankan 'app' { dart run build_runner build --delete-conflicting-outputs }

Write-Host '== 6/6 Test'
Jalankan 'packages/core' { flutter test }
Jalankan 'app' { flutter test }

Write-Host ''
Write-Host 'Selesai. Jalankan aplikasi: tekan F5 di VS Code (Ambang (debug)).'
