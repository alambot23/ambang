# Membuat APK siap pasang. Jalankan dari akar repo:
#   powershell -ExecutionPolicy Bypass -File tool/bangun_apk.ps1
# Opsi:
#   -PerArsitektur   buat 3 APK kecil (arm64, armeabi-v7a, x86_64) alih-alih satu APK universal
#   -EmailAdmin x@y  menampilkan menu Admin untuk email itu di build ini
param(
  [switch]$PerArsitektur,
  [string]$EmailAdmin = ''
)
$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '..')

function Jalankan($folder, [scriptblock]$perintah) {
  Push-Location $folder
  try { & $perintah; if ($LASTEXITCODE -ne 0) { throw "Gagal di $folder" } }
  finally { Pop-Location }
}

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) { throw 'Flutter belum ada di PATH.' }

Write-Host '== 1/6 Font'
& powershell -ExecutionPolicy Bypass -File tool/ambil_font.ps1
if ($LASTEXITCODE -ne 0) { throw 'Gagal mengambil font' }

Write-Host '== 2/6 Folder platform'
if (-not (Test-Path 'app/android')) {
  Jalankan 'app' { flutter create . --platforms=android,ios --org id.ambang --project-name ambang }
}

Write-Host '== 3/6 Paket, lokalisasi, kode Drift'
Jalankan 'packages/core' { flutter pub get }
Jalankan 'app' { flutter pub get }
Jalankan 'app' { flutter gen-l10n }
Jalankan 'app' { dart run build_runner build --delete-conflicting-outputs }

Write-Host '== 4/6 Identitas dan ikon'
dart tool/terapkan_identitas.dart
if ($LASTEXITCODE -ne 0) { throw 'Gagal menerapkan identitas' }
Jalankan 'app' { dart run flutter_launcher_icons }

Write-Host '== 5/6 Build APK rilis'
$argBuild = @('build', 'apk', '--release')
if ($PerArsitektur) { $argBuild += '--split-per-abi' }
if ($EmailAdmin -ne '') { $argBuild += "--dart-define=ADMIN_EMAILS=$EmailAdmin" }
Jalankan 'app' { flutter @argBuild }

Write-Host '== 6/6 Salin hasil'
New-Item -ItemType Directory -Force -Path hasil | Out-Null
$versi = (Select-String -Path app/pubspec.yaml -Pattern '^version:\s*(\S+)').Matches[0].Groups[1].Value -replace '\+.*',''
Get-ChildItem app/build/app/outputs/flutter-apk -Filter '*-release.apk' | ForEach-Object {
  $tujuan = Join-Path 'hasil' ($_.Name -replace '^app-', "Ambang-$versi-")
  Copy-Item $_.FullName $tujuan -Force
  $hash = (Get-FileHash $tujuan -Algorithm SHA256).Hash
  $mb = [math]::Round((Get-Item $tujuan).Length / 1MB, 1)
  Write-Host "  $tujuan  ($mb MB)"
  Write-Host "  SHA-256: $hash"
}
Write-Host ''
Write-Host 'Selesai. Kirim berkas di folder "hasil" ke HP.'
