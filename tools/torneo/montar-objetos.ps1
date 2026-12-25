# Anade al cliente y al servidor los objetos del salon de torneos de cartas (dibujos en obj.zip, lista objetos.txt).
# Con el cliente y el servidor cerrados. Hace copia de Tibia.dat, Tibia.spr e items.otb. Se puede repetir.
$ErrorActionPreference = 'Stop'
$log = Join-Path $PSScriptRoot 'montar-objetos.log'
try {
	$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
	if (Get-Process -Name 'pokedash*' -ErrorAction SilentlyContinue) { throw 'Cierra antes el cliente y el servidor del juego.' }
	$p = "$root\tools\pokeassets"
	Add-Type -Path "$p\Otb.cs", "$p\Things.cs", "$PSScriptRoot\ObjetosTorneo.cs" -ReferencedAssemblies System.Drawing, System.Core
	$obj = Join-Path $env:TEMP 'poketibia-torneo-obj'
	Expand-Archive -Path "$PSScriptRoot\obj.zip" -DestinationPath $obj -Force
	$c = "$root\bases\pokedashpota1.0_client\data\things\1098"
	$r = [TorneoItems]::Run("$c\Tibia.dat", "$c\Tibia.spr", "$root\bases\pokedashpota1.0\data\items\items.otb", "$PSScriptRoot\objetos.txt", $obj, $false)
	"OK: $r" | Tee-Object -FilePath $log
} catch {
	"ERROR: $($_.Exception.Message)" | Tee-Object -FilePath $log
}
