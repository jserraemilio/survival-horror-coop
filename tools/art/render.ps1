param(
    [switch]$Preview,
    [switch]$Creature,
    [switch]$RebuildModel,
    [string]$Blender = (Join-Path $env:LOCALAPPDATA 'Programs/Blender/blender-4.5.17-windows-x64/blender.exe')
)
$ErrorActionPreference = 'Stop'
if (!(Test-Path -LiteralPath $Blender -PathType Leaf)) {
    throw 'Falta Blender 4.5.17 LTS. Ejecuta tools/art/setup.ps1 o indica -Blender.'
}
$Blender = (Resolve-Path -LiteralPath $Blender).Path
$previousResources = $env:BLENDER_USER_RESOURCES
Push-Location (Join-Path $PSScriptRoot '../..')
try {
    $env:BLENDER_USER_RESOURCES = Join-Path (Get-Location).Path '.godot/art-pilot/blender-user'
    $character = if ($Creature) { 'creature' } else { 'survivor' }
    if ($RebuildModel) {
        & $Blender -b -t 6 --offline-mode --python-exit-code 1 --python "tools/art/build_${character}.py" -- --vendor .godot/art-pilot/install --output "art-source/$character.blend"
        if ($LASTEXITCODE -ne 0) { throw 'Falló la preparación del modelo' }
    }

    $output = if ($Preview) { '.godot/art-pilot' } else { "art/$character" }
    $arguments = @('--output', $output, '--work', ".godot/art-pilot/render/$character", '--character', $character)
    if ($Preview) { $arguments += '--preview' }
    & $Blender -b -t 6 --factory-startup --offline-mode "art-source/$character.blend" --python-exit-code 1 --python tools/art/render_sprites.py -- @arguments
    if ($LASTEXITCODE -ne 0) { throw 'Falló la exportación de sprites' }
} finally {
    $env:BLENDER_USER_RESOURCES = $previousResources
    Pop-Location
}
