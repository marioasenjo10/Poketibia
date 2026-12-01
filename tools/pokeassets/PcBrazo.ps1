# PC con brazo (objeto 47000, 2x2) movido 4 px a la derecha, que es lo que le cabe sin cortar el brazo
# (Mario, 1/12). El dibujo ya movido esta en pc_brazo\pc_47000_4px.png. El juego tiene que estar cerrado.
#   powershell -ExecutionPolicy Bypass -File tools\pokeassets\PcBrazo.ps1
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
if (Get-Process pokedash_OpenGL -ErrorAction SilentlyContinue) { throw 'El juego esta abierto: cierralo y vuelve a ejecutar esto.' }
Add-Type -Path "$PSScriptRoot\Otb.cs", "$PSScriptRoot\Things.cs", "$PSScriptRoot\SpriteSwap.cs" -ReferencedAssemblies System.Drawing
$data = "$root\bases\pokedashpota1.0_client\data\things\1098"
[SpriteSwap]::RunBig("$data\Tibia.dat", "$data\Tibia.spr", "$root\bases\pokedashpota1.0\data\items\items.otb", 47000, "$PSScriptRoot\pc_brazo\pc_47000_4px.png", $false)
