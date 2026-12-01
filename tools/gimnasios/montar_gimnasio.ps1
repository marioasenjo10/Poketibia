# Monta los graficos del gimnasio de Brock agrandado desde la imagen de Mario (screenshots/gimnasio-brock/sala-final.webp).
#   powershell -ExecutionPolicy Bypass -File tools\gimnasios\montar_gimnasio.ps1            # solo comprueba
#   powershell -ExecutionPolicy Bypass -File tools\gimnasios\montar_gimnasio.ps1 -Apply     # con cliente y servidor cerrados
# Despues: python tools\gimnasios\mapa_gimnasio.py --apply  y  tools\pokeassets\PruneBackups.ps1 -Apply
# Para rehacerlo, restaurar antes las copias de items.otb, Tibia.dat, Tibia.spr y el mapa de ANTES de montarlo.
param([switch]$Apply, [string]$Trabajo = (Join-Path $env:TEMP 'gimnasio-brock'))
$ErrorActionPreference = 'Stop'
$root = Resolve-Path (Join-Path $PSScriptRoot '..\..')
$here = $PSScriptRoot
New-Item -ItemType Directory -Force $Trabajo | Out-Null

# la imagen de Mario, a PNG (System.Drawing no lee webp)
Add-Type -AssemblyName PresentationCore
$stream = [System.IO.File]::OpenRead("$root\screenshots\gimnasio-brock\sala-final.webp")
$decoder = [System.Windows.Media.Imaging.BitmapDecoder]::Create($stream, 'PreservePixelFormat', 'OnLoad'); $stream.Close()
$encoder = New-Object System.Windows.Media.Imaging.PngBitmapEncoder; $encoder.Frames.Add($decoder.Frames[0])
$out = [System.IO.File]::Create("$Trabajo\sala_final.png"); $encoder.Save($out); $out.Close()

function Invoke-Step($file, [string[]]$arguments) {
	powershell -NoProfile -ExecutionPolicy Bypass -File "$here\$file" @arguments
	if ($LASTEXITCODE -ne 0) { throw "Ha fallado $file" }
}
Invoke-Step 'preparar_pista.ps1' @('-Imagen', "$Trabajo\sala_final.png", '-Salida', "$Trabajo\pista.png")
Invoke-Step 'preparar_adornos.ps1' @('-Imagen', "$Trabajo\sala_final.png", '-Pista', "$Trabajo\pista.png", '-Carpeta', $Trabajo)
# version elegida (30/11): afilada, suelo de abajo negro y adornos del juego
Invoke-Step 'nitidez_piezas.ps1' @('-Carpeta', $Trabajo, '-Salida', "$Trabajo\negro", '-Negro')
python "$here\nitidez_vista.py" "$Trabajo\negro" "$root\bases\pokedashpota1.0\data" montar "$Trabajo\plan.txt"
if ($LASTEXITCODE -ne 0) { throw 'No se ha podido escribir el plan' }
Invoke-Step 'render.ps1' @('-Scenes', 'suelo', '-Scale', '1')
Move-Item -Force "$here\suelo.png" "$Trabajo\suelo.png"
Remove-Item "$here\suelo.scene" -Confirm:$false

$p = "$root\tools\pokeassets"
Add-Type -Path "$p\Otb.cs", "$p\Things.cs", "$here\MontarGimnasio.cs" -ReferencedAssemblies System.Drawing, System.Core
$client = "$root\bases\pokedashpota1.0_client\data\things\1098"
[GymItems]::Run("$client\Tibia.dat", "$client\Tibia.spr", "$root\bases\pokedashpota1.0\data\items\items.otb",
	"$Trabajo\plan.txt", "$here\gimnasio_casillas.txt", 47100, -not $Apply)
