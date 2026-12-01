# Borde de la piscina del gimnasio de Misty (14x9 casillas, hueco de 12x7), con el mismo relieve que la
# plataforma de Brock: canto blanco arriba y a la izquierda, labio y sombra abajo y a la derecha.
param([Parameter(Mandatory = $true)][string]$Salida)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
function Brush($a, $r, $g, $b) { New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb($a, $r, $g, $b)) }
$edge = New-Object System.Drawing.Bitmap(460, 302)
$e = [System.Drawing.Graphics]::FromImage($edge)
for ($i = 0; $i -lt 8; $i++) {
	$e.FillRectangle((Brush (100 - $i * 12) 0 20 50), 6, (296 + $i), (448 + $i), 1)
	$e.FillRectangle((Brush (100 - $i * 12) 0 20 50), (454 + $i), 6, 1, 290)
}
$e.FillRectangle((Brush 255 150 170 196), 0, 288, 448, 8)
$e.FillRectangle((Brush 255 110 130 160), 448, 0, 6, 296)
for ($x = 0; $x -le 448; $x += 32) { $e.FillRectangle((Brush 255 80 98 128), $x, 288, 1, 8) }
$white = Brush 255 255 255 255
$e.FillRectangle($white, 0, 0, 448, 3)
$e.FillRectangle($white, 0, 0, 3, 288)
$e.FillRectangle($white, 0, 286, 448, 2)
# canto interior, entre el borde y la pista
$e.FillRectangle($white, 29, 29, 390, 3)
$e.FillRectangle($white, 29, 29, 3, 230)
$e.FillRectangle($white, 29, 256, 390, 3)
$e.FillRectangle($white, 416, 29, 3, 230)
$e.FillRectangle((Brush 90 0 30 80), 32, 32, 384, 6)
$e.Dispose(); $edge.Save($Salida); $edge.Dispose()
