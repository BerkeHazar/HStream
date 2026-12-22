<#
.SYNOPSIS
  HStream sürümünü GitHub Releases'e yayınlar.

.DESCRIPTION
  Eski HStream 1.x istemcileri güncellemeyi
  https://api.github.com/repos/BerkeHazar/HStream/releases/latest
  adresinden okur. Bu istemciler:
    - tag_name değerini kurulu sürümle sayısal olarak karşılaştırır,
    - yayındaki ilk *.apk ekini indirir.
  Bu yüzden yayın etiketi kurulu sürümden büyük olmalı (ör. v2.0.0) ve
  yayında HStream.apk adlı bir ek bulunmalıdır.

  Betik:
    1. APK'yı ve SHA-256 dosyasını hazırlar,
    2. GitHub'da taslak olmayan yeni bir yayın oluşturur,
    3. HStream.apk, HStream.apk.sha256 ve HStream-<sürüm>.apk dosyalarını yükler.

  Gerekli ortam değişkeni:
    GITHUB_TOKEN  (repo: public_repo kapsamı yeterli)

.EXAMPLE
  $env:GITHUB_TOKEN = "ghp_..."
  powershell -NoProfile -ExecutionPolicy Bypass -File tool/publish-release.ps1 -Tag v2.0.0 -ApkPath output/HStream-2.0.0.apk -NotesFile CHANGELOG.md
#>
param(
    [Parameter(Mandatory = $true)][string]$Tag,
    [Parameter(Mandatory = $true)][string]$ApkPath,
    [string]$Owner = "BerkeHazar",
    [string]$Repo = "HStream",
    [string]$AssetName = "HStream.apk",
    [string]$ReleaseName = "",
    [string]$NotesFile = "",
    [string]$Notes = "",
    [switch]$Draft,
    [switch]$Prerelease
)

$ErrorActionPreference = "Stop"

if (-not (Test-Path $ApkPath)) {
    throw "APK bulunamadı: $ApkPath"
}
$token = $env:GITHUB_TOKEN
if ([string]::IsNullOrWhiteSpace($token)) {
    throw "GITHUB_TOKEN ortam değişkeni tanımlı değil."
}

$version = $Tag.TrimStart("v", "V")
if ([string]::IsNullOrWhiteSpace($ReleaseName)) {
    $ReleaseName = "HStream $version"
}
if (-not [string]::IsNullOrWhiteSpace($NotesFile)) {
    if (-not (Test-Path $NotesFile)) { throw "Not dosyası bulunamadı: $NotesFile" }
    $Notes = Get-Content -Raw -Encoding UTF8 $NotesFile
}

$api = "https://api.github.com"
$headers = @{
    Authorization          = "Bearer $token"
    Accept                 = "application/vnd.github+json"
    "X-GitHub-Api-Version" = "2022-11-28"
    "User-Agent"           = "HStream-Release"
}

Write-Host "Sürüm kontrol ediliyor: $Tag"
$existing = $null
try {
    $existing = Invoke-RestMethod -Method Get -Uri "$api/repos/$Owner/$Repo/releases/tags/$Tag" -Headers $headers
} catch {
    $existing = $null
}
if ($null -ne $existing) {
    throw "$Tag yayını zaten var (id: $($existing.id)). Önce GitHub'dan silin veya farklı etiket kullanın."
}

$body = @{
    tag_name         = $Tag
    target_commitish = "main"
    name             = $ReleaseName
    body             = $Notes
    draft            = [bool]$Draft
    prerelease       = [bool]$Prerelease
    make_latest      = "true"
} | ConvertTo-Json -Depth 4

Write-Host "Yayın oluşturuluyor..."
$release = Invoke-RestMethod -Method Post -Uri "$api/repos/$Owner/$Repo/releases" `
    -Headers $headers -ContentType "application/json; charset=utf-8" `
    -Body ([System.Text.Encoding]::UTF8.GetBytes($body))

function Upload-Asset {
    param([string]$Path, [string]$Name)
    $uri = ($release.upload_url -replace "\{\?name,label\}", "") + "?name=" + [uri]::EscapeDataString($Name)
    $bytes = [System.IO.File]::ReadAllBytes($Path)
    Write-Host "Yükleniyor: $Name ($([math]::Round($bytes.Length / 1MB, 1)) MB)"
    $result = Invoke-RestMethod -Method Post -Uri $uri -Headers $headers `
        -ContentType "application/vnd.android.package-archive" -Body $bytes
    Write-Host "  -> $($result.browser_download_url)"
}

$tempDir = Join-Path $env:TEMP ("hstream-release-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempDir | Out-Null
try {
    # Eski istemci "ilk .apk eki"ni indirir; doğrudan bu adı yükle.
    Upload-Asset -Path $ApkPath -Name $AssetName

    $hash = (Get-FileHash -Algorithm SHA256 -Path $ApkPath).Hash.ToLowerInvariant()
    $shaPath = Join-Path $tempDir "$AssetName.sha256"
    [System.IO.File]::WriteAllText($shaPath, "$hash  $AssetName`n", (New-Object System.Text.UTF8Encoding($false)))
    Upload-Asset -Path $shaPath -Name "$AssetName.sha256"

    $versionedPath = Join-Path $tempDir "HStream-$version.apk"
    Copy-Item $ApkPath $versionedPath
    Upload-Asset -Path $versionedPath -Name "HStream-$version.apk"
} finally {
    Remove-Item -Recurse -Force $tempDir -ErrorAction SilentlyContinue
}

Write-Host ""
Write-Host "Yayın hazır: $($release.html_url)"
Write-Host "Eski 1.x istemcileri /releases/latest üzerinden $Tag sürümünü görür."
