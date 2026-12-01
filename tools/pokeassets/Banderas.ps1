# Banderas grandes del selector de idioma (cliente: modules/client_locales). 192x128, dibujadas a 4x y reducidas,
# con las esquinas redondeadas. Las pequenas (32x22) de la pantalla de entrada no se tocan.
#   powershell -ExecutionPolicy Bypass -File tools\pokeassets\Banderas.ps1
param(
	[string]$Out = (Join-Path $PSScriptRoot '..\..\bases\pokedashpota1.0_client\data\images\flags\big')
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$Out = [System.IO.Path]::GetFullPath($Out)
New-Item -ItemType Directory -Force $Out | Out-Null

$S = 4; $W = 192 * $S; $H = 128 * $S; $R = 22 * $S

function C($hex) { [System.Drawing.ColorTranslator]::FromHtml($hex) }
function B($hex) { New-Object System.Drawing.SolidBrush((C $hex)) }
function Star($g, $brush, $cx, $cy, $r) {
	$pts = New-Object 'System.Collections.Generic.List[System.Drawing.PointF]'
	for ($i = 0; $i -lt 10; $i++) {
		$rad = if ($i % 2 -eq 0) { $r } else { $r * 0.382 }
		$a = [Math]::PI * ($i * 36 - 90) / 180
		$pts.Add((New-Object System.Drawing.PointF(($cx + $rad * [Math]::Cos($a)), ($cy + $rad * [Math]::Sin($a)))))
	}
	$g.FillPolygon($brush, $pts.ToArray())
}
function New-Flag($name, $paint) {
	$bmp = New-Object System.Drawing.Bitmap($W, $H)
	$g = [System.Drawing.Graphics]::FromImage($bmp)
	$g.SmoothingMode = 'AntiAlias'
	$g.Clear([System.Drawing.Color]::Transparent)
	$path = New-Object System.Drawing.Drawing2D.GraphicsPath
	$path.AddArc(0, 0, 2 * $R, 2 * $R, 180, 90); $path.AddArc($W - 2 * $R, 0, 2 * $R, 2 * $R, 270, 90)
	$path.AddArc($W - 2 * $R, $H - 2 * $R, 2 * $R, 2 * $R, 0, 90); $path.AddArc(0, $H - 2 * $R, 2 * $R, 2 * $R, 90, 90)
	$path.CloseFigure()
	$g.SetClip($path)
	& $paint $g
	# brillo suave arriba y sombra abajo, para que no quede plana
	$gloss = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Rectangle(0, 0, $W, $H)),
		[System.Drawing.Color]::FromArgb(46, 255, 255, 255), [System.Drawing.Color]::FromArgb(40, 0, 0, 0), 90.0)
	$g.FillRectangle($gloss, 0, 0, $W, $H)
	$g.ResetClip()
	$g.DrawPath((New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(150, 10, 12, 16), (2.2 * $S))), $path)
	$g.Dispose()
	$small = New-Object System.Drawing.Bitmap(192, 128)
	$sg = [System.Drawing.Graphics]::FromImage($small)
	$sg.InterpolationMode = 'HighQualityBicubic'; $sg.PixelOffsetMode = 'HighQuality'; $sg.SmoothingMode = 'HighQuality'
	$sg.DrawImage($bmp, 0, 0, 192, 128)
	$sg.Dispose(); $bmp.Dispose()
	$small.Save("$Out\$name.png", [System.Drawing.Imaging.ImageFormat]::Png)
	$small.Dispose()
}

# --- Estados Unidos (en) ---
New-Flag 'en' {
	param($g)
	$stripe = $H / 13.0
	for ($i = 0; $i -lt 13; $i++) {
		$g.FillRectangle((B $(if ($i % 2 -eq 0) { '#B22234' } else { '#FFFFFF' })), 0, ($i * $stripe), $W, ($stripe + 1))
	}
	$cw = $W * 0.4; $ch = $stripe * 7
	$g.FillRectangle((B '#3C3B6E'), 0, 0, $cw, $ch)
	$white = B '#FFFFFF'
	for ($row = 0; $row -lt 9; $row++) {
		$count = if ($row % 2 -eq 0) { 6 } else { 5 }
		for ($i = 0; $i -lt $count; $i++) {
			$x = if ($row % 2 -eq 0) { $cw * (($i + 0.5) / 6.0) } else { $cw * (($i + 1.0) / 6.0) }
			Star $g $white $x ($ch * (($row + 0.7) / 9.4)) ($stripe * 0.34)
		}
	}
}

# --- Espana (es): sin escudo (Mario, 1/12) ---
New-Flag 'es' {
	param($g)
	$g.FillRectangle((B '#AA151B'), 0, 0, $W, $H)
	$g.FillRectangle((B '#F1BF00'), 0, ($H * 0.25), $W, ($H * 0.5))
}

# --- Brasil (pt) ---
New-Flag 'pt' {
	param($g)
	$g.FillRectangle((B '#009B3A'), 0, 0, $W, $H)
	$g.FillPolygon((B '#FEDF00'), [System.Drawing.PointF[]]@(
		(New-Object System.Drawing.PointF(($W * 0.5), ($H * 0.1))), (New-Object System.Drawing.PointF(($W * 0.93), ($H * 0.5))),
		(New-Object System.Drawing.PointF(($W * 0.5), ($H * 0.9))), (New-Object System.Drawing.PointF(($W * 0.07), ($H * 0.5)))))
	$r = $H * 0.3; $cx = $W * 0.5; $cy = $H * 0.5
	$circle = New-Object System.Drawing.Drawing2D.GraphicsPath
	$circle.AddEllipse(($cx - $r), ($cy - $r), (2 * $r), (2 * $r))
	$g.FillPath((B '#002776'), $circle)
	$g.SetClip($circle)
	$band = New-Object System.Drawing.Pen((C '#FFFFFF'), ($H * 0.075))
	$g.DrawArc($band, ($cx - $r * 1.5), ($cy - $r * 0.15), ($r * 3.0), ($r * 1.5), 200, 140)
	$white = B '#FFFFFF'
	foreach ($p in @(@(-0.5, -0.45), @(-0.15, -0.55), @(0.3, -0.5), @(0.55, -0.15), @(-0.6, 0.0), @(0.0, -0.2), @(0.25, 0.15), @(-0.3, 0.2), @(0.5, 0.35), @(-0.1, 0.5), @(0.1, -0.05))) {
		Star $g $white ($cx + $p[0] * $r) ($cy + $p[1] * $r) ($H * 0.022)
	}
	$g.ResetClip()
}
Get-ChildItem $Out | ForEach-Object { "$($_.Name) $($_.Length)" }
