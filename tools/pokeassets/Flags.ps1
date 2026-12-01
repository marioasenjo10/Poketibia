# Banderas planas de la ventana de entrada (es, pt = Brasil, en = EE. UU.), a 32x22: el tamano al que se ven,
# para que el cliente no las reescale. Se dibujan a 8x y se reducen. -Preview deja ademas una ampliacion.
#   powershell -File tools\pokeassets\Flags.ps1 [-Preview ruta.png]
param([string]$Preview)
Add-Type -AssemblyName System.Drawing
$out = Join-Path $PSScriptRoot '..\..\bases\pokedashpota1.0_client\data\images\flags'
$W = 32; $H = 22; $S = 8

function Color([string]$hex) { [System.Drawing.ColorTranslator]::FromHtml($hex) }
function Brush([string]$hex) { New-Object System.Drawing.SolidBrush (Color $hex) }
function Rect($g, $hex, $x, $y, $w, $h) { $g.FillRectangle((Brush $hex), [single]($x * $S), [single]($y * $S), [single]($w * $S), [single]($h * $S)) }
function Oval($g, $hex, $x, $y, $w, $h) { $g.FillEllipse((Brush $hex), [single]($x * $S), [single]($y * $S), [single]($w * $S), [single]($h * $S)) }
function Points($list) { [System.Drawing.PointF[]]($list | ForEach-Object { New-Object System.Drawing.PointF([single]($_[0] * $S), [single]($_[1] * $S)) }) }

function Draw-Spain($g) {
	Rect $g '#C60B1E' 0 0 32 22
	Rect $g '#FFC400' 0 6 32 10
	# escudo simplificado, a la izquierda
	Rect $g '#C60B1E' 8 9 5 5
	Oval $g '#C60B1E' 8 11.5 5 4
	Rect $g '#FFFFFF' 10.5 10 1.5 2
	Rect $g '#FFC400' 9 12 1.5 2
	Rect $g '#8A1020' 8.5 7.5 4 1.5
	Rect $g '#E8E8E8' 6.5 9 1 6
	Rect $g '#E8E8E8' 13.5 9 1 6
}

function Draw-Brazil($g) {
	Rect $g '#009B3A' 0 0 32 22
	$g.FillPolygon((Brush '#FEDF00'), (Points @(@(16, 2), @(29.5, 11), @(16, 20), @(2.5, 11))))
	Oval $g '#002776' 10.5 5.5 11 11
	$pen = New-Object System.Drawing.Pen((Color '#FFFFFF'), [single](1.3 * $S))
	$state = $g.Save()
	$path = New-Object System.Drawing.Drawing2D.GraphicsPath
	$path.AddEllipse([single](10.5 * $S), [single](5.5 * $S), [single](11 * $S), [single](11 * $S))
	$g.SetClip($path)
	$g.DrawArc($pen, [single](4 * $S), [single](9.5 * $S), [single](20 * $S), [single](16 * $S), [single]225, [single]110)
	$g.Restore($state)
}

function Draw-UnitedStates($g) {
	# 11 franjas de 2 pixeles: con 13 saldrian borrosas a este tamano
	for ($i = 0; $i -lt 11; $i++) { Rect $g $(if ($i % 2 -eq 0) { '#B22234' } else { '#FFFFFF' }) 0 ($i * 2) 32 2 }
	Rect $g '#3C3B6E' 0 0 15 12
	# estrellas de un pixel, en filas alternas
	foreach ($row in 0..4) {
		$odd = $row % 2
		foreach ($column in 0..(3 - $odd)) { Rect $g '#FFFFFF' (2 + 3 * $column + 2 * $odd) (2 + 2 * $row) 1 1 }
	}
}

$flags = [ordered]@{ es = ${function:Draw-Spain}; pt = ${function:Draw-Brazil}; en = ${function:Draw-UnitedStates} }
$made = @()
foreach ($code in $flags.Keys) {
	$big = New-Object System.Drawing.Bitmap(($W * $S), ($H * $S))
	$g = [System.Drawing.Graphics]::FromImage($big)
	$g.SmoothingMode = 'AntiAlias'
	& $flags[$code] $g
	$g.Dispose()
	$small = New-Object System.Drawing.Bitmap($W, $H, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
	# cada pixel es la media de su bloque de 8x8: los bordes rectos quedan nitidos
	foreach ($y in 0..($H - 1)) {
		foreach ($x in 0..($W - 1)) {
			$r = 0; $gr = 0; $bl = 0
			foreach ($dy in 0..($S - 1)) {
				foreach ($dx in 0..($S - 1)) {
					$c = $big.GetPixel($x * $S + $dx, $y * $S + $dy)
					$r += $c.R; $gr += $c.G; $bl += $c.B
				}
			}
			$n = $S * $S
			# borde un poco mas oscuro para que se recorten sobre el fondo
			$shade = if ($x -eq 0 -or $y -eq 0 -or $x -eq $W - 1 -or $y -eq $H - 1) { 0.65 } else { 1.0 }
			$small.SetPixel($x, $y, [System.Drawing.Color]::FromArgb(255, [int]($r / $n * $shade), [int]($gr / $n * $shade), [int]($bl / $n * $shade)))
		}
	}
	$g = [System.Drawing.Graphics]::FromImage($small)
	$g.Dispose()
	$small.Save((Join-Path $out "$code.png"), [System.Drawing.Imaging.ImageFormat]::Png)
	$made += $small
	$big.Dispose()
}

if ($Preview) {
	$sheet = New-Object System.Drawing.Bitmap(($W * 8 * 3 + 80), ($H * 8 + 40))
	$g = [System.Drawing.Graphics]::FromImage($sheet)
	$g.Clear((Color '#23262d'))
	$g.InterpolationMode = 'NearestNeighbor'
	$g.PixelOffsetMode = 'Half'
	for ($i = 0; $i -lt 3; $i++) { $g.DrawImage($made[$i], (20 + $i * ($W * 8 + 20)), 20, ($W * 8), ($H * 8)) }
	$g.Dispose()
	$sheet.Save($Preview, [System.Drawing.Imaging.ImageFormat]::Png)
}
"banderas escritas en $out"
