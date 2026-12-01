# Un objeto por cada orbe de evolucion shiny, con el dibujo de su rareza.
#   python tools\orbids.py --apply                                        # reparto y nombres en items.xml
#   powershell -ExecutionPolicy Bypass -File tools\pokeassets\OrbIds.ps1            # solo comprueba
#   powershell -ExecutionPolicy Bypass -File tools\pokeassets\OrbIds.ps1 -Apply     # con cliente y servidor cerrados
param([switch]$Apply)
$ErrorActionPreference = 'Stop'
$root = Resolve-Path (Join-Path $PSScriptRoot '..\..')
$t = $PSScriptRoot
Add-Type -Path "$t\Otb.cs", "$t\Things.cs", "$t\OrbIds.cs" -ReferencedAssemblies System.Drawing, System.Core
[OrbIds]::Run("$root\bases\pokedashpota1.0_client\data\things\1098\Tibia.dat",
	"$root\bases\pokedashpota1.0\data\items\items.otb", "$t\orb_ids.txt", -not $Apply)
