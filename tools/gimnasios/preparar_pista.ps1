# Recorta la pista de la imagen de Mario (sala-final) a 12x7 casillas de 32 px (384x224):
#   - columnas 2 a 13: la tierra con sus lineas y piedras (x 397-1074, y 255-667 de la imagen);
#   - la piedra de arriba sobresale de la tierra: se recorta aparte (roca.png y roca.txt, su sitio en el suelo de la
#     sala) para pintarla encima de la baldosa de arriba;
#   - columnas 1 y 14: tierra de la propia pista, con las casillas de los entrenadores (sus lineas blancas).
#   powershell -ExecutionPolicy Bypass -File tools\gimnasios\preparar_pista.ps1 -Imagen sala.png -Salida pista.png
param([Parameter(Mandatory = $true)][string]$Imagen, [Parameter(Mandatory = $true)][string]$Salida, [ValidateSet('A', 'C')][string]$Variante = 'A')
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$src = New-Object System.Drawing.Bitmap((Resolve-Path $Imagen).Path)
$px = [System.Drawing.GraphicsUnit]::Pixel
function New-Rect($x, $y, $w, $h) { New-Object System.Drawing.Rectangle($x, $y, $w, $h) }

# 1) la imagen tal cual: la tierra empieza en y 255, y la piedra grande sobresale por encima (va aparte, ver 5)
$clean = New-Object System.Drawing.Bitmap($src.Width, $src.Height)
$g = [System.Drawing.Graphics]::FromImage($clean)
$g.DrawImage($src, (New-Rect 0 0 $src.Width $src.Height), 0, 0, $src.Width, $src.Height, $px)
# los cuadros viejos de los entrenadores estaban fuera de la pista: se tapa el trozo que entraba en la tierra con
# tierra de al lado (a la izquierda x 397-421, a la derecha x 1051-1074; lineas en y 410 y 514)
foreach ($patch in @(@(397, 440), @(1049, 1006))) {
	$g.DrawImage($src, (New-Rect $patch[0] 401 25 20), $patch[1], 438, 25, 20, $px)
	$g.DrawImage($src, (New-Rect $patch[0] 505 25 20), $patch[1], 468, 25, 20, $px)
}
$g.Dispose()

# 2) las 12 columnas centrales
$court = New-Object System.Drawing.Bitmap(448, 224)
$c = [System.Drawing.Graphics]::FromImage($court)
$c.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$c.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
$wrap = New-Object System.Drawing.Imaging.ImageAttributes
$wrap.SetWrapMode([System.Drawing.Drawing2D.WrapMode]::TileFlipXY)
$c.DrawImage($clean, (New-Rect 32 0 384 224), 397, 255, 677, 412, $px, $wrap)
# 3) los lados: tierra sin lineas de la propia pista, en espejo para que no se note la junta
# (entre las lineas de arriba y de abajo, y 292-630, para que no se cuelen trozos de linea)
$c.DrawImage($clean, (New-Rect 0 0 32 224), 450, 292, 57, 338, $px, $wrap)
$c.DrawImage($clean, (New-Rect 416 0 32 224), 960, 292, 57, 338, $px, $wrap)

# 4) las casillas de los entrenadores
$white = [System.Drawing.Color]::FromArgb(255, 240, 232, 220)
if ($Variante -eq 'A') {
	# pista mas corta con los cuadros PEGADOS a los extremos, como en el dibujo original: puestos en las columnas 2 y
	# 11 (9 casillas). Fuera de las lineas nuevas se repone tierra limpia de la propia pista (en espejo)
	$left = 96; $right = 346
	$copy = $court.Clone()
	function Copy-Dirt($fromX, $toX, $width, [bool]$mirror) {
		$part = New-Object System.Drawing.Bitmap($width, 224)
		$pg = [System.Drawing.Graphics]::FromImage($part)
		$pg.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
		$pg.DrawImage($copy, (New-Rect 0 0 $width 224), $fromX, 24, $width, 176, $px)
		$pg.Dispose()
		if ($mirror) { $part.RotateFlip([System.Drawing.RotateFlipType]::RotateNoneFlipX) }
		$c.DrawImage($part, (New-Rect $toX 0 $width 224), 0, 0, $width, 224, $px)
		$part.Dispose()
	}
	Copy-Dirt 104 40 62 $true           # a la izquierda de la linea nueva (x 40-102)
	Copy-Dirt 104 0 40 $false
	Copy-Dirt 278 340 62 $true          # y a la derecha (x 340-448)
	Copy-Dirt 270 402 46 $false
	$copy.Dispose()
	$pen = New-Object System.Drawing.Pen($white, 4)
	$c.DrawLine($pen, $left, 13, $left, 211)
	$c.DrawLine($pen, $right, 13, $right, 211)
	$c.DrawLine($pen, ($left - 1), 15, 104, 15); $c.DrawLine($pen, ($left - 1), 209, 104, 209)
	$c.DrawLine($pen, 338, 15, ($right + 1), 15); $c.DrawLine($pen, 338, 209, ($right + 1), 209)
	$c.DrawRectangle($pen, 58, 90, 38, 38)
	$c.DrawRectangle($pen, $right, 90, 38, 38)
}
else {
	# cuadros sueltos dentro de la pista, a 7 casillas (columnas 3 y 10). Algo corridos arriba a la izquierda, que es
	# como el juego dibuja a los personajes
	$pen = New-Object System.Drawing.Pen($white, 3)
	foreach ($column in 3, 10) { $c.DrawRectangle($pen, ($column * 32 - 6), 90, 38, 38) }
}
# (los usa el paso 5)
$sx = 384.0 / 677; $sy = 224.0 / 412
$c.Dispose()
# la pista queda en 12x7: fuera 32 px de tierra lisa a cada lado (de x 16 a 48 y de 400 a 432); lo del medio no se
# mueve de su sitio en el mapa
$narrow = New-Object System.Drawing.Bitmap(384, 224)
$n = [System.Drawing.Graphics]::FromImage($narrow)
foreach ($slice in @(@(0, 0, 16), @(48, 16, 352), @(432, 368, 16))) {
	$n.DrawImage($court, (New-Rect $slice[1] 0 $slice[2] 224), $slice[0], 0, $slice[2], 224, $px)
}
$n.Dispose()
$narrow.Save($Salida, [System.Drawing.Imaging.ImageFormat]::Png)
$narrow.Dispose()

# 5) la piedra de arriba con sus piedrecitas; contorno trazado sobre una ampliacion x6 con origen (620, 222)
$stone = New-Object System.Drawing.Drawing2D.GraphicsPath
$outline = @(300,200, 310,170, 340,130, 362,95, 385,72, 430,66, 470,86, 510,100, 560,108, 600,135, 640,170, 668,200, 692,250, 682,290,
	650,320, 620,345, 560,362, 520,385, 470,392, 420,400, 380,396, 345,375, 322,352, 296,335, 292,300, 296,240)
$points = New-Object 'System.Drawing.PointF[]' ($outline.Count / 2)
for ($i = 0; $i -lt $points.Count; $i++) { $points[$i] = New-Object System.Drawing.PointF([single](620 + $outline[2 * $i] / 6.0), [single](222 + $outline[2 * $i + 1] / 6.0)) }
$stone.AddPolygon($points)
foreach ($p in '122,162,214,272', '700,180,808,252', '696,304,760,360', '212,296,272,362', '142,334,200,372', '40,366,84,432',
	'122,396,180,446', '216,394,272,444', '74,446,122,488', '300,396,332,446', '308,466,346,512', '606,402,656,448',
	'678,408,748,496', '538,470,622,539', '412,450,446,490', '404,508,434,539') {
	$q = $p -split ',' | ForEach-Object { [double]$_ / 6.0 }
	$stone.AddEllipse([single](620 + $q[0]), [single](222 + $q[1]), [single]($q[2] - $q[0]), [single]($q[3] - $q[1]))
}
$stone.FillMode = 'Winding'
$box = $stone.GetBounds()
$rock = New-Object System.Drawing.Bitmap([int][Math]::Ceiling($box.Width * $sx), [int][Math]::Ceiling($box.Height * $sy))
$r = [System.Drawing.Graphics]::FromImage($rock)
$r.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$r.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$r.ScaleTransform([single]$sx, [single]$sy)
$r.TranslateTransform(-$box.X, -$box.Y)
$r.FillPath((New-Object System.Drawing.TextureBrush($src)), $stone)
$r.Dispose()
$folder = Split-Path $Salida
$rock.Save((Join-Path $folder 'roca.png'), [System.Drawing.Imaging.ImageFormat]::Png)
# en el suelo de la sala (18x11 casillas) la tierra de las columnas centrales empieza en (96, 64)
Set-Content (Join-Path $folder 'roca.txt') ('{0} {1}' -f [int](64 + ($box.X - 397) * $sx), [int](64 + ($box.Y - 255) * $sy))
$rock.Dispose(); $src.Dispose(); $clean.Dispose(); $court.Dispose()
"pista lista: $Salida"
