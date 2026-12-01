# Gates of expertise en acero y neon (GateDesign.cs).
#   powershell -ExecutionPolicy Bypass -File tools\pokeassets\GateDesign.ps1 -Preview salida.png           # solo vista previa
#   powershell -ExecutionPolicy Bypass -File tools\pokeassets\GateDesign.ps1 -Preview salida.png -Apply    # cambia Tibia.spr/.dat
param([Parameter(Mandatory = $true)][string]$Preview, [switch]$Apply)
$ErrorActionPreference = 'Stop'
$root = Resolve-Path (Join-Path $PSScriptRoot '..\..')
$t = $PSScriptRoot
Add-Type -Path "$t\Otb.cs","$t\Things.cs","$t\GateDesign.cs" -ReferencedAssemblies System.Drawing,System.Core
$client = "$root\bases\pokedashpota1.0_client\data\things\1098"
# las puertas de nivel (levelDoors de data/global.lua)
$global = Get-Content "$root\bases\pokedashpota1.0\data\global.lua" | Where-Object { $_ -match '^levelDoors\s*=' }
$ids = [int[]]([regex]::Matches($global, '\d+') | ForEach-Object { [int]$_.Value } | Sort-Object -Unique)
# las verdes (12095-12204) tienen otro dibujo de puerta: se dejan como estan
$ids = [int[]]($ids | Where-Object { $_ -lt 12000 -or $_ -gt 12300 })
[GateDesign]::Run("$client\Tibia.dat", "$client\Tibia.spr", "$root\bases\pokedashpota1.0\data\items\items.otb",
	$ids, $Preview, -not $Apply)
