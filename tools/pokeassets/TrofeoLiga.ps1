# Trofeo de la Liga (objeto 30198, 2x2) con el dibujo de Mario, y las imagenes de la ventana de campeon.
# El juego tiene que estar cerrado.
#   powershell -ExecutionPolicy Bypass -File tools\pokeassets\TrofeoLiga.ps1            # instala
#   ... -Folder <carpeta con Tibia.dat y Tibia.spr> -Images <carpeta>                  # para probar en copias
param(
	[string]$Folder = '',
	[string]$Images = ''
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$real = $Folder -eq ''
if ($real) {
	if (Get-Process pokedash_OpenGL -ErrorAction SilentlyContinue) { throw 'El juego esta abierto: cierralo y vuelve a ejecutar esto.' }
	$Folder = "$root\bases\pokedashpota1.0_client\data\things\1098"
}
if ($Images -eq '') { $Images = "$root\bases\pokedashpota1.0_client\modules\game_tasks\images" }
Add-Type -Path "$PSScriptRoot\Otb.cs", "$PSScriptRoot\Things.cs", "$PSScriptRoot\SpriteSwap.cs" -ReferencedAssemblies System.Drawing
[SpriteSwap]::RunBig("$Folder\Tibia.dat", "$Folder\Tibia.spr", "$root\bases\pokedashpota1.0\data\items\items.otb", 30198, "$PSScriptRoot\trofeo_liga\trofeo_64.png", $false)

# ventana de campeon: el trofeo grande (con los rayos) y el de la tarjeta, desde el dibujo a mas resolucion
$art = New-Object System.Drawing.Bitmap("$PSScriptRoot\trofeo_liga\trofeo_original.png")
function New-Canvas($w, $h) {
	$script:bmp = New-Object System.Drawing.Bitmap($w, $h)
	$script:g = [System.Drawing.Graphics]::FromImage($script:bmp)
	$script:g.SmoothingMode = 'AntiAlias'
	$script:g.InterpolationMode = 'HighQualityBicubic'
	$script:g.PixelOffsetMode = 'HighQuality'
}
function Add-Art($cx, $cy, $max) {
	$k = [Math]::Min($max / $art.Width, $max / $art.Height)
	$w = [int]($art.Width * $k); $h = [int]($art.Height * $k)
	$script:g.DrawImage($art, [int]($cx - $w / 2), [int]($cy - $h / 2), $w, $h)
}
function Save-Canvas($name) { $script:g.Dispose(); $script:bmp.Save("$Images\$name.png"); $script:bmp.Dispose() }
New-Canvas 256 164
$cx = 128; $cy = 82
foreach ($i in 0..17) {
	$a = $i * 20 * [Math]::PI / 180; $b = $a + 8 * [Math]::PI / 180
	$points = [System.Drawing.PointF[]]@(
		(New-Object System.Drawing.PointF($cx, $cy)),
		(New-Object System.Drawing.PointF(($cx + 112 * [Math]::Cos($a)), ($cy + 82 * [Math]::Sin($a)))),
		(New-Object System.Drawing.PointF(($cx + 112 * [Math]::Cos($b)), ($cy + 82 * [Math]::Sin($b)))))
	$g.FillPolygon((New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(40, 242, 193, 78))), $points)
}
Add-Art $cx $cy 150
Save-Canvas 'champion_trophy'
New-Canvas 44 44
Add-Art 22 22 44
Save-Canvas 'champion_cup'
$art.Dispose()
'Ventana de campeon actualizada'
