# Installs the pinned production toolchain in the current Windows profile.
param([switch]$BlenderOnly)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$cache = Join-Path $root '.godot/art-pilot/install'
$previousResources = $env:BLENDER_USER_RESOURCES
$null = New-Item -ItemType Directory -Force $cache

function Get-Archive([string]$Url, [string]$Path, [string]$Sha256) {
    if (!(Test-Path -LiteralPath $Path) -or (Get-FileHash -LiteralPath $Path).Hash -ne $Sha256) {
        curl.exe -fsSL --retry 2 $Url -o $Path
        if ($LASTEXITCODE -ne 0) { throw "Error de descarga de $Path" }
    }
    if ((Get-FileHash -LiteralPath $Path).Hash -ne $Sha256) {
        throw "SHA-256 inesperado para $Path"
    }
}

$folder = Join-Path $env:LOCALAPPDATA 'Programs/Blender'
$stem = 'blender-4.5.17-windows-x64'
$blender = Join-Path $folder "$stem/blender.exe"
if (!(Test-Path -LiteralPath $blender)) {
    $archive = Join-Path $cache "$stem.zip"
    Get-Archive "https://download.blender.org/release/Blender4.5/$stem.zip" $archive '282b9bfc14065d6341c0d70d83992f80bde09d99e0099bff260c94bbec93803d'
    $null = New-Item -ItemType Directory -Force $folder
    tar.exe -xf $archive -C $folder
    if ($LASTEXITCODE -ne 0) { throw 'No se pudo extraer Blender' }
}
& $blender --version | Select-Object -First 1
if ($BlenderOnly) { return }

try {
    $env:BLENDER_USER_RESOURCES = Join-Path $root '.godot/art-pilot/blender-user'
    $extension = Join-Path $cache 'mpfb.zip'
    $mpfb = 'c075b3e9b94b8e5556a5f03f4653602d02ea306de08126e8f55ed6dee28a2dad'
    Get-Archive "https://extensions.blender.org/download/sha256:$mpfb/add-on-mpfb-v2.0.18.zip" $extension $mpfb
    & $blender --offline-mode --command extension install-file -r user_default -e $extension
    if ($LASTEXITCODE -ne 0) { throw 'No se pudo activar MPFB' }

    $systemAssets = Join-Path $cache 'mh-system.zip'
    Get-Archive 'https://files.makehumancommunity.org/asset_packs/makehuman_system_assets/makehuman_system_assets_cc0.zip' $systemAssets 'b542127a8e25547c7c29c19f2d1d2adb9a664c80396ecd694095dbc8028a0107'
    $assets = Join-Path $cache 'mh-system'
    $null = New-Item -ItemType Directory -Force $assets
    $paths = @(tar.exe -tf $systemAssets | Where-Object {
        $_ -match '^(clothes/(male_casualsuit03|male_casualsuit05|shoes03|shoes04)|hair/(short01|short02)|skins/middleage_caucasian_male)/'
    })
    if ($LASTEXITCODE -ne 0 -or $paths.Count -eq 0) { throw 'Paquete de recursos CC0 incompleto' }
    tar.exe -xf $systemAssets -C $assets $paths
    if ($LASTEXITCODE -ne 0) { throw 'No se pudieron preparar los recursos CC0' }

    $animation = Join-Path $cache 'ual1.zip'
    $ual = 'cc73fc4e495b82958207316596317a3f40b9fa38065bde1027937452da537724'
    if (!(Test-Path -LiteralPath $animation) -or (Get-FileHash -LiteralPath $animation).Hash -ne $ual) {
        $download = Invoke-RestMethod -Method Post 'https://quaternius.itch.io/universal-animation-library/file/17958403?source=game_download&as_props=1'
        Get-Archive $download.url $animation $ual
    }
    tar.exe -xf $animation -C $cache
    if ($LASTEXITCODE -ne 0) { throw 'No se pudo preparar UAL1' }

    $animation = Join-Path $cache 'ual2.zip'
    $ual = '4008ea208a604773a2b2177d965f0f5d3195498b5bf838c3f5785d68e95f2a68'
    if (!(Test-Path -LiteralPath $animation) -or (Get-FileHash -LiteralPath $animation).Hash -ne $ual) {
        $download = Invoke-RestMethod -Method Post 'https://quaternius.itch.io/universal-animation-library-2/file/17958478?source=game_download&as_props=1'
        Get-Archive $download.url $animation $ual
    }
    tar.exe -xf $animation -C $cache
    if ($LASTEXITCODE -ne 0) { throw 'No se pudo preparar UAL2' }
} finally {
    $env:BLENDER_USER_RESOURCES = $previousResources
}
