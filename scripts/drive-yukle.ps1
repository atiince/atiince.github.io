<#
.SYNOPSIS
  Bir klasörü rclone ile Google Drive'a yükler ve sonra doğrular.

.DESCRIPTION
  'rclone copy' ile yalnızca eksik veya değişmiş dosyaları yükler (Drive'da hiçbir
  şeyi silmez), ardından 'rclone check --one-way' ile karşılaştırır.
  Her şey kullanıcı klasöründeki bir günlük dosyasına yazılır.

.PARAMETER Kaynak
  Yüklenecek yerel klasör. Örnek: "D:\KaynakKlasor"

.PARAMETER Hedef
  Drive'daki hedef. Örnek: "gdrive:Yedek/KaynakKlasor"

.PARAMETER Deneme
  Hiçbir şey yüklemeden ne yapılacağını gösterir (--dry-run).

.PARAMETER AyniAnda
  Aynı anda yüklenecek dosya sayısı. Varsayılan: 4

.PARAMETER DogrulamaYok
  Yüklemeden sonra doğrulama yapma.

.EXAMPLE
  .\drive-yukle.ps1 -Kaynak "D:\KaynakKlasor" -Hedef "gdrive:Yedek/KaynakKlasor" -Deneme

.EXAMPLE
  .\drive-yukle.ps1 -Kaynak "D:\KaynakKlasor" -Hedef "gdrive:Yedek/KaynakKlasor"
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$Kaynak,
    [Parameter(Mandatory = $true)][string]$Hedef,
    [switch]$Deneme,
    [ValidateRange(1, 32)][int]$AyniAnda = 4,
    [switch]$DogrulamaYok
)

$ErrorActionPreference = 'Stop'

if (-not (Get-Command rclone -ErrorAction SilentlyContinue)) {
    Write-Error "rclone bulunamadı. Önce kur: winget install Rclone.Rclone"
}

if (-not (Test-Path -LiteralPath $Kaynak -PathType Container)) {
    Write-Error "Kaynak klasör bulunamadı: $Kaynak"
}

if ($Hedef -notmatch '^[^:\\/]+:') {
    Write-Error "Hedef 'bağlantıadı:klasör' biçiminde olmalı. Örnek: gdrive:Yedek/KaynakKlasor"
}

$zaman = Get-Date -Format 'yyyyMMdd-HHmmss'
$gunluk = Join-Path $env:USERPROFILE "rclone-yukleme-$zaman.log"

$haricler = @(
    '--exclude', 'desktop.ini',
    '--exclude', 'Thumbs.db',
    '--exclude', '*.lnk'
)

$kopyaArgs = @('copy', $Kaynak, $Hedef) + $haricler + @(
    '--transfers', "$AyniAnda",
    '--checkers', '8',
    '--tpslimit', '10',
    '--drive-chunk-size', '64M',
    '--drive-stop-on-upload-limit',
    '--progress',
    '--log-file', $gunluk,
    '--log-level', 'INFO'
)

if ($Deneme) {
    $kopyaArgs += '--dry-run'
    Write-Host "Deneme çalıştırması: hiçbir dosya yüklenmeyecek." -ForegroundColor Yellow
}

Write-Host "Kaynak : $Kaynak"
Write-Host "Hedef  : $Hedef"
Write-Host "Günlük : $gunluk"
Write-Host ""

& rclone @kopyaArgs
$kopyaKodu = $LASTEXITCODE

if ($kopyaKodu -ne 0) {
    Write-Host ""
    Write-Host "rclone copy $kopyaKodu koduyla bitti. Ayrıntılar: $gunluk" -ForegroundColor Red
    Write-Host "Aynı komutu tekrar çalıştırırsan kaldığı yerden devam eder."
    exit $kopyaKodu
}

if ($Deneme -or $DogrulamaYok) {
    Write-Host ""
    Write-Host "Bitti." -ForegroundColor Green
    exit 0
}

Write-Host ""
Write-Host "Yükleme bitti. Doğrulanıyor..." -ForegroundColor Cyan

$kontrolArgs = @('check', $Kaynak, $Hedef, '--one-way') + $haricler + @(
    '--log-file', $gunluk,
    '--log-level', 'INFO'
)

& rclone @kontrolArgs
$kontrolKodu = $LASTEXITCODE

if ($kontrolKodu -eq 0) {
    Write-Host "Doğrulama başarılı: tüm dosyalar Drive'da ve aynı." -ForegroundColor Green
} else {
    Write-Host "Doğrulamada farklar bulundu. Ayrıntılar: $gunluk" -ForegroundColor Red
    Write-Host "Yükleme komutunu tekrar çalıştırıp sonra yeniden doğrulayabilirsin."
}

exit $kontrolKodu
