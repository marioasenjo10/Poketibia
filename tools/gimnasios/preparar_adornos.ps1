# De la imagen de Mario (sala-final) saca, con la luz subida para que pegue con el gimnasio gris:
#   suelo.png    (576x352) baldosas de la imagen para toda la sala de 18x11, con la pista en la casilla (2, 2)
#   antesala.png (384x128) las mismas baldosas para la parte de abajo (12x4)
#   golem.png / onix.png   las estatuas recortadas con su peana, con fondo transparente
#   powershell -ExecutionPolicy Bypass -File tools\gimnasios\preparar_adornos.ps1 -Imagen sala.png -Pista pista.png -Carpeta salida
param([Parameter(Mandatory = $true)][string]$Imagen, [Parameter(Mandatory = $true)][string]$Pista, [Parameter(Mandatory = $true)][string]$Carpeta)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$src = New-Object System.Drawing.Bitmap((Resolve-Path $Imagen).Path)
$px = [System.Drawing.GraphicsUnit]::Pixel

# mas luz: aclara las sombras, sube un poco el brillo y quita parte del tono calido
function Add-Light($bmp, [double]$gamma, [double]$gain, [double]$grey) {
	for ($y = 0; $y -lt $bmp.Height; $y++) {
		for ($x = 0; $x -lt $bmp.Width; $x++) {
			$c = $bmp.GetPixel($x, $y)
			if ($c.A -eq 0) { continue }
			$l = 0.30 * $c.R + 0.59 * $c.G + 0.11 * $c.B
			$v = foreach ($n in $c.R, $c.G, $c.B) {
				$m = $n + ($l - $n) * $grey
				[int][Math]::Min(255, 255 * [Math]::Pow($m / 255.0, $gamma) * $gain)
			}
			$bmp.SetPixel($x, $y, [System.Drawing.Color]::FromArgb($c.A, $v[0], $v[1], $v[2]))
		}
	}
}

function New-Canvas($w, $h) {
	$b = New-Object System.Drawing.Bitmap($w, $h)
	$g = [System.Drawing.Graphics]::FromImage($b)
	$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
	$g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
	return $b, $g
}

# una baldosa de la imagen (columna y fila de su cuadricula de 57,5 px desde 52,25) a 32x32
function Get-Slab($col, $row) {
	$b, $g = New-Canvas 32 32
	$wrap = New-Object System.Drawing.Imaging.ImageAttributes
	$wrap.SetWrapMode([System.Drawing.Drawing2D.WrapMode]::TileFlipXY)
	$g.DrawImage($src, (New-Object System.Drawing.Rectangle(0, 0, 32, 32)), [int](52 + $col * 57.5), [int](25 + $row * 57.5), 57, 57, $px, $wrap)
	$g.Dispose()
	Add-Light $b 0.70 1.18 0.60
	return $b
}
$plain = @((Get-Slab 3 4), (Get-Slab 4 4), (Get-Slab 4 5))
$carved = @((Get-Slab 5 3), (Get-Slab 7 3), (Get-Slab 10 3), (Get-Slab 3 5), (Get-Slab 3 9), (Get-Slab 3 10), (Get-Slab 2 9))

# Plataforma de una casilla alrededor de la pista, un poco mas alta que el resto del suelo, como en la imagen:
# baldosas mas claras, luz arriba y a la izquierda, y por abajo y por la derecha el canto de la propia imagen y su sombra
function Add-Platform($g) {
	$x0 = 32; $y0 = 32; $w = 16 * 32; $h = 9 * 32
	$random = New-Object System.Random(3)
	for ($y = 0; $y -lt 9; $y++) {
		for ($x = 0; $x -lt 16; $x++) {
			if ($x -ge 1 -and $x -le 14 -and $y -ge 1 -and $y -le 7) { continue }
			if (($x + $y) % 3 -eq 0) { $tile = $carved[$random.Next($carved.Count)] } else { $tile = $plain[$random.Next($plain.Count)] }
			$g.DrawImage($tile, $x0 + $x * 32, $y0 + $y * 32, 32, 32)
		}
	}
	$g.FillRectangle((New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(34, 255, 246, 230))), $x0, $y0, $w, $h)
	# sombra sobre el suelo de abajo
	for ($i = 0; $i -lt 8; $i++) {
		$shade = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb((120 - $i * 14), 0, 0, 0))
		$g.FillRectangle($shade, $x0 + 6, $y0 + $h + 9 + $i, $w + 1 + $i, 1)
		$g.FillRectangle($shade, $x0 + $w + 7 + $i, $y0 + 8, 1, $h + 2 + $i)
	}
	# el canto: la tira de abajo y la de la derecha de la propia imagen
	$bottom, $gb = New-Canvas 64 10
	$gb.DrawImage($src, (New-Object System.Drawing.Rectangle(0, 0, 64, 10)), 440, 668, 96, 15, $px)
	$gb.Dispose(); Add-Light $bottom 0.72 1.15 0.45
	for ($x = 0; $x -lt $w; $x += 64) {
		$part = [Math]::Min(64, $w - $x)
		$g.DrawImage($bottom, (New-Object System.Drawing.Rectangle(($x0 + $x), ($y0 + $h), $part, 10)), 0, 0, $part, 10, $px)
	}
	$side, $gs = New-Canvas 8 48
	$gs.DrawImage($src, (New-Object System.Drawing.Rectangle(0, 0, 8, 48)), 1087, 540, 12, 72, $px)
	$gs.Dispose(); Add-Light $side 0.72 1.15 0.45
	for ($y = 0; $y -lt $h + 10; $y += 48) {
		$part = [Math]::Min(48, $h + 10 - $y)
		$g.DrawImage($side, (New-Object System.Drawing.Rectangle(($x0 + $w), ($y0 + $y), 8, $part)), 0, 0, 8, $part, $px)
	}
	$light = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(190, 232, 222, 205), 2)
	$dark = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(210, 25, 14, 8), 1)
	$g.DrawLine($light, $x0, $y0 + 1, $x0 + $w, $y0 + 1)
	$g.DrawLine($light, $x0 + 1, $y0, $x0 + 1, $y0 + $h)
	$g.DrawLine($light, $x0, $y0 + $h - 1, $x0 + $w, $y0 + $h - 1)
	$g.DrawLine($dark, $x0 - 1, $y0 - 1, $x0 + $w, $y0 - 1)
	$g.DrawLine($dark, $x0 - 1, $y0 - 1, $x0 - 1, $y0 + $h)
	$g.DrawLine($dark, $x0, $y0 + $h + 10, $x0 + $w + 8, $y0 + $h + 10)
}

function Save-Floor($cols, $rows, $seed, $court, $file) {
	$b, $g = New-Canvas ($cols * 32) ($rows * 32)
	$random = New-Object System.Random($seed)
	for ($y = 0; $y -lt $rows; $y++) {
		for ($x = 0; $x -lt $cols; $x++) {
			if ($random.Next(100) -lt 28) { $tile = $carved[$random.Next($carved.Count)] } else { $tile = $plain[$random.Next($plain.Count)] }
			$g.DrawImage($tile, $x * 32, $y * 32, 32, 32)
		}
	}
	# el suelo de abajo un poco mas oscuro, para que la plataforma destaque
	$g.FillRectangle((New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(48, 0, 0, 0))), 0, 0, $cols * 32, $rows * 32)
	if ($court) {
		Add-Platform $g
		$picture = [System.Drawing.Image]::FromFile($court)
		$g.DrawImage($picture, 64, 64, $picture.Width, $picture.Height)
		$picture.Dispose()
	}
	$g.Dispose(); $b.Save($file, [System.Drawing.Imaging.ImageFormat]::Png); $b.Dispose()
}
Save-Floor 18 11 7 (Resolve-Path $Pista).Path (Join-Path $Carpeta 'suelo.png')
Save-Floor 12 4 11 $null (Join-Path $Carpeta 'antesala.png')

# contornos trazados sobre una ampliacion x6 con origen (ox, oy)
function Save-Cutout($name, $ox, $oy, [int[]]$points, [double]$grey = 0.40) {
	$outline = New-Object 'System.Drawing.PointF[]' ($points.Count / 2)
	for ($i = 0; $i -lt $outline.Count; $i++) {
		$outline[$i] = New-Object System.Drawing.PointF([single]($ox + $points[2 * $i] / 6.0), [single]($oy + $points[2 * $i + 1] / 6.0))
	}
	$path = New-Object System.Drawing.Drawing2D.GraphicsPath
	$path.AddPolygon($outline)
	$box = $path.GetBounds()
	$w = [int][Math]::Ceiling($box.Width * 32 / 57.5); $h = [int][Math]::Ceiling($box.Height * 32 / 57.5)
	$b, $g = New-Canvas $w $h
	$g.ScaleTransform([single](32 / 57.5), [single](32 / 57.5))
	$g.TranslateTransform(-$box.X, -$box.Y)
	$brush = New-Object System.Drawing.TextureBrush($src)
	$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
	$g.FillPath($brush, $path)
	$g.Dispose()
	Add-Light $b 0.70 1.18 $grey
	$b.Save((Join-Path $Carpeta "$name.png"), [System.Drawing.Imaging.ImageFormat]::Png)
	"$name ${w}x$h"
	$b.Dispose()
}
Save-Cutout 'golem' 590 55 @(100,290, 150,245, 205,240, 245,275, 292,300, 305,350, 362,325, 420,272, 500,252, 566,248, 556,225, 548,112, 600,80, 685,84,
	735,102, 782,162, 802,262, 808,300, 800,388, 852,425, 892,468, 892,795, 935,825, 940,878, 905,892, 440,892, 405,850, 398,735, 425,640,
	412,545, 395,522, 335,570, 242,584, 172,522, 122,420, 96,378)
Save-Cutout 'onix' 1035 55 @(105,300, 135,245, 138,150, 165,128, 178,74, 222,74, 240,160, 262,112, 312,70, 362,58, 452,62, 502,108, 562,138,
	578,205, 612,232, 636,302, 646,372, 652,420, 695,430, 722,482, 732,862, 700,890, 222,890, 170,842, 158,760, 176,718, 180,545, 162,500,
	128,470, 104,428)
# adornos de las paredes (casi sin quitar color, para que los cristales y el mineral sigan naranjas)
Save-Cutout 'estandarte' 800 0 @(35,0, 675,0, 735,110, 795,230, 895,440, 898,468, 830,465, 800,440, 720,470, 680,486, 560,496, 480,470,
	380,462, 300,455, 250,472, 235,420, 180,300, 120,180, 60,60) 0.05
Save-Cutout 'brasero' 745 70 @(110,60, 150,50, 182,100, 232,95, 266,150, 300,190, 310,242, 292,290, 262,320, 286,360, 332,400, 340,442,
	300,452, 268,410, 240,392, 130,396, 112,442, 74,442, 70,390, 84,340, 40,290, 24,240, 44,200, 76,150, 90,100) 0.05
Save-Cutout 'cristal' 270 130 @(115,70, 150,60, 186,90, 226,160, 260,232, 284,240, 295,180, 325,128, 352,140, 366,200, 356,300, 372,342,
	350,392, 300,406, 240,392, 170,386, 100,352, 70,310, 66,200, 100,178, 120,186, 112,120) 0.10
Save-Cutout 'cristales' 10 500 @(205,130, 236,118, 292,136, 428,236, 438,112, 462,94, 522,100, 546,190, 582,232, 570,300, 580,380, 530,412,
	550,500, 572,522, 602,560, 592,642, 560,702, 500,702, 430,652, 300,662, 280,722, 200,742, 120,722, 40,612, 30,578, 130,560, 140,540,
	118,420, 130,378, 250,386, 245,334, 320,330, 330,280, 270,260, 214,180) 0.10
Save-Cutout 'mina' 1150 170 @(55,350, 80,320, 120,298, 130,250, 180,224, 216,200, 194,110, 240,98, 270,160, 306,184, 300,230, 316,234,
	318,75, 360,68, 480,200, 500,110, 540,78, 592,94, 622,180, 616,260, 666,300, 668,440, 616,460, 646,500, 656,640, 660,740, 540,750,
	530,800, 470,822, 380,816, 360,740, 300,692, 288,580, 312,540, 306,450, 296,470, 260,486, 230,462, 150,500, 110,496, 100,450, 64,444) 0.10
Save-Cutout 'pico' 1155 300 @(165,330, 170,280, 240,178, 262,128, 330,94, 420,78, 502,80, 522,96, 470,116, 380,136, 346,160, 420,230,
	482,300, 490,250, 500,200, 560,140, 612,124, 632,150, 590,180, 560,222, 600,300, 642,360, 652,482, 600,532, 560,522, 530,570, 380,570,
	330,500, 340,430, 380,420, 345,380, 345,300, 392,280, 300,190, 270,200, 210,300, 186,346) 0.15
Save-Cutout 'vagoneta' 1145 435 @(100,158, 172,150, 182,174, 324,174, 326,90, 510,88, 540,98, 688,94, 688,420, 668,430, 688,500, 610,500,
	594,440, 390,450, 380,476, 300,476, 290,450, 90,446, 74,400, 116,370, 120,320, 146,250, 130,200, 100,186) 0.10
$src.Dispose()
