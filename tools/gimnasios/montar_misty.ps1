# Monta los graficos del gimnasio de Misty (la pista es la piscina). Todo sale de dibujos del juego mas el borde.
#   powershell -ExecutionPolicy Bypass -File tools\gimnasios\montar_misty.ps1            # solo comprueba y deja una vista
#   powershell -ExecutionPolicy Bypass -File tools\gimnasios\montar_misty.ps1 -Apply     # con cliente y servidor cerrados
# Despues: python tools\gimnasios\misty_sala.py mapa --apply  y  tools\pokeassets\PruneBackups.ps1 -Apply
# Para rehacerlo, restaurar antes las copias de items.otb, Tibia.dat, Tibia.spr y el mapa de ANTES de montarlo.
param([switch]$Apply, [string]$Trabajo = (Join-Path $env:TEMP 'gimnasio-misty'))
$ErrorActionPreference = 'Stop'
$root = Resolve-Path (Join-Path $PSScriptRoot '..\..')
$here = $PSScriptRoot
New-Item -ItemType Directory -Force $Trabajo | Out-Null

function Invoke-Step($file, [string[]]$arguments) {
	powershell -NoProfile -ExecutionPolicy Bypass -File "$here\$file" @arguments
	if ($LASTEXITCODE -ne 0) { throw "Ha fallado $file" }
}
function Invoke-Design([string[]]$arguments) {
	python "$here\misty_sala.py" @arguments
	if ($LASTEXITCODE -ne 0) { throw 'Ha fallado misty_sala.py' }
}
Invoke-Step 'misty_borde.ps1' @('-Salida', "$Trabajo\borde.png")
Invoke-Design @('vista', $Trabajo)
Invoke-Step 'render.ps1' @('-Scenes', 'misty', '-Scale', '1')
Move-Item -Force "$here\misty.png" "$Trabajo\vista.png"
Invoke-Design @('montar', $Trabajo, "$Trabajo\plan.txt")
Invoke-Step 'render.ps1' @('-Scenes', 'suelo', '-Scale', '1')
Move-Item -Force "$here\suelo.png" "$Trabajo\suelo.png"
Remove-Item "$here\suelo.scene", "$here\misty.scene" -Confirm:$false

$p = "$root\tools\pokeassets"
Add-Type -Path "$p\Otb.cs", "$p\Things.cs", "$here\MontarGimnasio.cs" -ReferencedAssemblies System.Drawing, System.Core
$client = "$root\bases\pokedashpota1.0_client\data\things\1098"
[GymItems]::Run("$client\Tibia.dat", "$client\Tibia.spr", "$root\bases\pokedashpota1.0\data\items\items.otb",
	"$Trabajo\plan.txt", "$here\misty_casillas.txt", 47400, -not $Apply)
"vista de la sala: $Trabajo\vista.png"
