# Mengunduh font (SIL Open Font License) ke packages/core/assets/fonts. Windows PowerShell.
$ErrorActionPreference = 'Stop'
$tujuan = Join-Path $PSScriptRoot '..\packages\core\assets\fonts'
New-Item -ItemType Directory -Force -Path $tujuan | Out-Null
$dasar = 'https://raw.githubusercontent.com/google/fonts/main/ofl'

function Ambil($url, $nama) {
  $berkas = Join-Path $tujuan $nama
  if ((Test-Path $berkas) -and ((Get-Item $berkas).Length -gt 0)) { Write-Host "sudah ada: $nama"; return }
  Write-Host "mengunduh: $nama"
  Invoke-WebRequest -Uri $url -OutFile $berkas
}

Ambil "$dasar/plusjakartasans/PlusJakartaSans%5Bwght%5D.ttf" 'PlusJakartaSans-Variable.ttf'
Ambil "$dasar/plusjakartasans/OFL.txt" 'OFL-PlusJakartaSans.txt'
Ambil "$dasar/sourceserif4/SourceSerif4%5Bopsz,wght%5D.ttf" 'SourceSerif4-Variable.ttf'
Ambil "$dasar/sourceserif4/OFL.txt" 'OFL-SourceSerif4.txt'
