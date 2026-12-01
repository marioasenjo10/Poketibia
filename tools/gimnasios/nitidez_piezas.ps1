# Version "nitida" de las piezas de Mario que se quedan (pista, estatuas y estandarte): reducir con menos aclarado,
# afilar, subir contraste y, en lo recortado, borde duro con contorno oscuro como los graficos del juego.
# No redibuja nada. Tambien crea la plataforma (relieve de lineas limpias) como capa transparente sobre suelos del juego.
#   powershell -ExecutionPolicy Bypass -File tools\gimnasios\nitidez_piezas.ps1 -Carpeta <piezas actuales> -Salida <carpeta>
# Con -Negro: el suelo de abajo casi negro y la plataforma gris oscuro.
param([Parameter(Mandatory = $true)][string]$Carpeta, [Parameter(Mandatory = $true)][string]$Salida, [switch]$Negro)
$lower = if ($Negro) { 175 } else { 22 }
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
New-Item -ItemType Directory -Force $Salida | Out-Null
Add-Type -TypeDefinition @"
using System;
using System.Drawing;
public static class Sharp
{
	static int Clamp(double v) { return (int)Math.Max(0, Math.Min(255, Math.Round(v))); }
	public static Bitmap Apply(Bitmap src, double amount, double contrast, bool cutout)
	{
		var res = new Bitmap(src.Width, src.Height);
		for (int y = 0; y < src.Height; y++)
			for (int x = 0; x < src.Width; x++)
			{
				var c = src.GetPixel(x, y);
				double r = 0, g = 0, b = 0, n = 0;
				for (int dy = -1; dy <= 1; dy++)
					for (int dx = -1; dx <= 1; dx++)
					{
						int nx = x + dx, ny = y + dy;
						if (nx < 0 || ny < 0 || nx >= src.Width || ny >= src.Height) continue;
						var o = src.GetPixel(nx, ny);
						if (o.A < 128) continue;
						r += o.R; g += o.G; b += o.B; n++;
					}
				if (n == 0) { r = c.R; g = c.G; b = c.B; n = 1; }
				Func<int, double, int> f = (v, blur) => Clamp(((v + (v - blur) * amount) - 115) * contrast + 115);
				int a = cutout ? (c.A >= 128 ? 255 : 0) : c.A;
				res.SetPixel(x, y, Color.FromArgb(a, f(c.R, r / n), f(c.G, g / n), f(c.B, b / n)));
			}
		if (!cutout) return res;
		var outlined = (Bitmap)res.Clone();
		for (int y = 0; y < res.Height; y++)
			for (int x = 0; x < res.Width; x++)
			{
				if (res.GetPixel(x, y).A != 0) continue;
				bool touches = (x > 0 && res.GetPixel(x - 1, y).A != 0) || (x < res.Width - 1 && res.GetPixel(x + 1, y).A != 0)
					|| (y > 0 && res.GetPixel(x, y - 1).A != 0) || (y < res.Height - 1 && res.GetPixel(x, y + 1).A != 0);
				if (touches) outlined.SetPixel(x, y, Color.FromArgb(235, 22, 16, 12));
			}
		return outlined;
	}
}
"@ -ReferencedAssemblies System.Drawing

foreach ($piece in @(@('pista', 0.75, 1.10, $false), @('golem', 0.9, 1.16, $true), @('onix', 0.9, 1.16, $true), @('estandarte', 0.8, 1.10, $true),
		@('brasero', 0.8, 1.14, $true), @('cristal', 0.8, 1.14, $true), @('cristales', 0.8, 1.14, $true),
		@('mina', 0.9, 1.20, $true), @('pico', 0.9, 1.22, $true), @('vagoneta', 0.9, 1.20, $true), @('roca', 0.8, 1.12, $true))) {
	$source = New-Object System.Drawing.Bitmap((Join-Path $Carpeta "$($piece[0]).png"))
	# con sitio alrededor para el contorno
	$pad = if ($piece[3]) { 1 } else { 0 }
	$padded = New-Object System.Drawing.Bitmap(($source.Width + 2 * $pad), ($source.Height + 2 * $pad))
	$g = [System.Drawing.Graphics]::FromImage($padded); $g.DrawImage($source, $pad, $pad, $source.Width, $source.Height); $g.Dispose()
	$result = [Sharp]::Apply($padded, $piece[1], $piece[2], $piece[3])
	$result.Save((Join-Path $Salida "$($piece[0]).png"), [System.Drawing.Imaging.ImageFormat]::Png)
	$source.Dispose(); $padded.Dispose(); $result.Dispose()
}

function Get-Brush($a, $r, $g, $b) { New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb($a, $r, $g, $b)) }

# plataforma: 16x11 casillas, transparente. La plataforma ocupa 14x9 desde (32,32) y la pista va en (64,64)
$layer = New-Object System.Drawing.Bitmap(512, 352)
$g = [System.Drawing.Graphics]::FromImage($layer)
$g.CompositingMode = 'SourceCopy'
$g.FillRectangle((Get-Brush $lower 0 0 0), 0, 0, 512, 352)                  # suelo de abajo
$top = if ($Negro) { Get-Brush 48 0 0 0 } else { Get-Brush 52 255 248 232 }
$g.FillRectangle($top, 32, 32, 448, 288)                                     # plataforma
$g.CompositingMode = 'SourceOver'
for ($i = 0; $i -lt 6; $i++) {
	$g.FillRectangle((Get-Brush (130 - $i * 20) 0 0 0), 38, (328 + $i), (450 + $i), 1)
	$g.FillRectangle((Get-Brush (130 - $i * 20) 0 0 0), (486 + $i), 38, 1, 290)
}
$g.FillRectangle((Get-Brush 255 112 106 98), 32, 320, 448, 8)               # canto de abajo
$g.FillRectangle((Get-Brush 255 76 71 66), 480, 32, 6, 296)                 # canto de la derecha
for ($x = 32; $x -le 480; $x += 32) { $g.FillRectangle((Get-Brush 255 38 34 30), $x, 320, 1, 8) }
for ($y = 32; $y -le 320; $y += 32) { $g.FillRectangle((Get-Brush 255 38 34 30), 480, $y, 6, 1) }
$g.FillRectangle((Get-Brush 255 214 206 192), 32, 319, 448, 2)
$g.FillRectangle((Get-Brush 255 28 24 20), 32, 328, 454, 1)
$g.FillRectangle((Get-Brush 255 214 206 192), 32, 32, 448, 2)
$g.FillRectangle((Get-Brush 255 214 206 192), 32, 32, 2, 288)
$g.FillRectangle((Get-Brush 255 28 24 20), 31, 31, 450, 1)
$g.FillRectangle((Get-Brush 255 28 24 20), 31, 31, 1, 290)
$court = [System.Drawing.Image]::FromFile((Join-Path $Salida 'pista.png'))
$g.DrawImage($court, 64, 64, 384, 224)
$court.Dispose()
# la piedra de arriba, encima de la plataforma (1 px menos por el margen del contorno)
$spot = (Get-Content (Join-Path $Carpeta 'roca.txt')) -split ' '
$rock = [System.Drawing.Image]::FromFile((Join-Path $Salida 'roca.png'))
$g.DrawImage($rock, ([int]$spot[0] - 1), ([int]$spot[1] - 1), $rock.Width, $rock.Height)
$rock.Dispose(); $g.Dispose()
$layer.Save((Join-Path $Salida 'plataforma.png'), [System.Drawing.Imaging.ImageFormat]::Png); $layer.Dispose()
$dark = New-Object System.Drawing.Bitmap(384, 128)
$g = [System.Drawing.Graphics]::FromImage($dark); $g.FillRectangle((Get-Brush $lower 0 0 0), 0, 0, 384, 128); $g.Dispose()
$dark.Save((Join-Path $Salida 'sombra_recibidor.png'), [System.Drawing.Imaging.ImageFormat]::Png); $dark.Dispose()
'piezas nitidas listas'
