param(
    [switch]$RebuildModel,
    [string]$Blender = (Join-Path $env:LOCALAPPDATA 'Programs/Blender/blender-4.5.17-windows-x64/blender.exe')
)
$ErrorActionPreference = 'Stop'
if (!(Test-Path -LiteralPath $Blender -PathType Leaf)) {
    throw 'Falta Blender 4.5.17 LTS. Ejecuta tools/art/setup.ps1 -BlenderOnly o indica -Blender.'
}
$Blender = (Resolve-Path -LiteralPath $Blender).Path
$previousResources = $env:BLENDER_USER_RESOURCES
Push-Location (Join-Path $PSScriptRoot '../..')
try {
    $env:BLENDER_USER_RESOURCES = Join-Path (Get-Location).Path '.godot/art-pilot/blender-user'
    $model = 'art-source/mansion-furniture.blend'
    if ($RebuildModel) {
        & $Blender -b -t 6 --factory-startup --offline-mode --python-exit-code 1 --python tools/art/build_furniture.py -- --output $model
        if ($LASTEXITCODE -ne 0) { throw 'Falló la creación del modelo de mobiliario' }
    }
    & $Blender -b -t 6 --factory-startup --offline-mode $model --python-exit-code 1 --python tools/art/render_furniture.py -- --output art/furniture/mansion.png --catalog game/mansion/furniture_catalog.gd --work .godot/art-pilot/render/furniture
    if ($LASTEXITCODE -ne 0) { throw 'Falló la exportación del mobiliario' }
} finally {
    $env:BLENDER_USER_RESOURCES = $previousResources
    Pop-Location
}
