# Pone el Salon de Torneos en el mapa (mapa-salon.parche). Con el servidor cerrado. Deja copia del mapa.
# Piso 10, puerta en 494,1451; se entra por el portal de la zona de pesca (366,1321,8).
$ErrorActionPreference = 'Stop'
$log = Join-Path $PSScriptRoot 'poner-en-mapa.log'
try {
	$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
	if (Get-Process -Name 'pokedashpota*' -ErrorAction SilentlyContinue) { throw 'Cierra antes el servidor del juego.' }
	Add-Type -Path "$PSScriptRoot\ParcheMapa.cs"
	$r = [ParcheMapa]::Run("$root\bases\pokedashpota1.0\data\world\global_dash.otbm", "$PSScriptRoot\mapa-salon.parche")
	"OK: $r" | Tee-Object -FilePath $log
} catch {
	"ERROR: $($_.Exception.Message)" | Tee-Object -FilePath $log
}
