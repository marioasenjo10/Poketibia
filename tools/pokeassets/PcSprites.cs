using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;

// Imagenes de los Pokemon para la ventana del PC: el dibujo del mapa (quieto, mirando abajo) recortado a
// lo que se ve y centrado en un cuadrado. El lienzo del juego no esta centrado (esta pensado para pisar una
// casilla), y por eso en el PC unos salian a la izquierda y otros a la derecha.
public static class PcSprites
{
	public static string Run(string datPath, string sprPath, int[] lookTypes, string outDir)
	{
		var dat = Dat.Load(datPath); var spr = Spr.Load(sprPath);
		Directory.CreateDirectory(outDir);
		int done = 0;
		var missing = new List<int>();
		foreach (int look in lookTypes)
		{
			DatThing t;
			if (!dat.Creatures.TryGetValue(look, out t)) { missing.Add(look); continue; }
			int w = t.Width * 32, h = t.Height * 32;
			int dir = t.PatX > 2 ? 2 : 0;
			using (var full = new Bitmap(w, h, PixelFormat.Format32bppArgb))
			{
				int x1 = w, y1 = h, x2 = -1, y2 = -1;
				for (int hy = 0; hy < t.Height; hy++)
					for (int wx = 0; wx < t.Width; wx++)
					{
						// primer fotograma, primera capa
						uint sid = dat.SpriteAt(t.SpritePositions[(dir * t.Layers * t.Height + hy) * t.Width + wx]);
						if (sid == 0) continue;
						var px = spr.Decode(sid);
						for (int y = 0; y < 32; y++)
							for (int x = 0; x < 32; x++)
							{
								int i = (y * 32 + x) * 4;
								if (px[i + 3] == 0) continue;
								int X = (t.Width - 1 - wx) * 32 + x, Y = (t.Height - 1 - hy) * 32 + y;
								full.SetPixel(X, Y, Color.FromArgb(px[i + 3], px[i], px[i + 1], px[i + 2]));
								if (px[i + 3] > 20) { x1 = Math.Min(x1, X); x2 = Math.Max(x2, X); y1 = Math.Min(y1, Y); y2 = Math.Max(y2, Y); }
							}
					}
				if (x2 < 0) { missing.Add(look); continue; }
				// lienzo cuadrado: la casilla del PC lo amplia hasta su tamano, asi que el margen decide cuanto
				// ocupa el dibujo. Un Pokemon pequeno ocupa el 68 % de la casilla y uno grande hasta el 95 %
				int cw = x2 - x1 + 1, ch = y2 - y1 + 1;
				int big = Math.Max(Math.Max(cw, ch), 20);
				double part = Math.Min(0.95, Math.Max(0.68, 0.68 + (big - 24) * 0.012));
				int side = (int)Math.Round(big / part);
				using (var res = new Bitmap(side, side, PixelFormat.Format32bppArgb))
				{
					for (int y = 0; y < ch; y++)
						for (int x = 0; x < cw; x++)
							res.SetPixel((side - cw) / 2 + x, (side - ch) / 2 + y, full.GetPixel(x1 + x, y1 + y));
					res.Save(Path.Combine(outDir, look + ".png"), ImageFormat.Png);
				}
				done++;
			}
		}
		return done + " imagenes; sin dibujo: " + (missing.Count == 0 ? "ninguna" : string.Join(",", missing));
	}
}
