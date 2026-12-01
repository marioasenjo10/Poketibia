using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.IO;
using System.Linq;

// Gates of expertise (puertas de nivel) en acero y neon: cambia la hoja de madera y deja la pared de cada zona.
// La hoja es la misma en casi todas las puertas: son los pixeles que coinciden entre las de referencia.
// No pisa sprites (otros objetos los comparten): anade los nuevos al final de Tibia.spr.
// Uso (PowerShell): Add-Type -Path Otb.cs,Things.cs,GateDesign.cs -ReferencedAssemblies System.Drawing,System.Core
//   [GateDesign]::Run(dat, spr, otb, [int[]]idsCerradas, vistaPrevia.png, $true)   # $true = solo vista previa
// Cada id cerrado incluye tambien el abierto (id + 1). Ejecutar UNA vez sobre los dibujos originales.
public static class GateDesign
{
	static readonly int[] Vert = { 6905, 1259, 5112, 1245, 5292, 9281 };
	static readonly int[] Horiz = { 8557, 5103, 5121, 7038, 6265, 1247 };

	static Color C(int r, int g, int b) { return Color.FromArgb(r, g, b); }
	static readonly Color[] Body = { C(14, 18, 28), C(48, 62, 84), C(96, 116, 142), C(150, 170, 192) };
	static readonly Color[] Band = { C(0, 90, 130), C(0, 190, 235), C(190, 250, 255) };

	static Dat dat; static Spr spr; static Otb otb;

	static DatThing Thing(int serverId)
	{
		foreach (var it in otb.Items)
			if (it.ServerId == serverId)
			{
				DatThing t;
				return dat.Items.TryGetValue(it.ClientId, out t) ? t : null;
			}
		return null;
	}

	// posicion en Tibia.dat del sprite de la casilla (hx, hy) en la capa y fotograma dados
	static int Pos(DatThing t, int phase, int layer, int hx, int hy)
	{
		return t.SpritePositions[((phase * t.Layers + layer) * t.Height + hy) * t.Width + hx];
	}

	// el objeto 2x2 tal como se ve (capas una encima de otra)
	static Color[,] Compose(DatThing t, int phase)
	{
		var res = new Color[64, 64];
		for (int l = 0; l < t.Layers; l++)
			for (int hy = 0; hy < 2; hy++)
				for (int hx = 0; hx < 2; hx++)
				{
					uint sid = dat.SpriteAt(Pos(t, phase, l, hx, hy));
					if (sid == 0) continue;
					var px = spr.Decode(sid);
					for (int y = 0; y < 32; y++)
						for (int x = 0; x < 32; x++)
						{
							int i = (y * 32 + x) * 4;
							if (px[i + 3] != 0) res[(1 - hx) * 32 + x, (1 - hy) * 32 + y] = Color.FromArgb(px[i + 3], px[i], px[i + 1], px[i + 2]);
						}
				}
		return res;
	}

	static Dictionary<Point, int> Reference(int[] group, int offset)
	{
		var imgs = group.Select(i => Compose(Thing(i + offset), 0)).ToList();
		var res = new Dictionary<Point, int>();
		for (int y = 0; y < 64; y++)
			for (int x = 0; x < 64; x++)
			{
				var best = imgs.Select(i => i[x, y].ToArgb()).GroupBy(v => v).OrderByDescending(g => g.Count()).First();
				if (best.Count() >= 4 && Color.FromArgb(best.Key).A > 0) res[new Point(x, y)] = best.Key;
			}
		return res;
	}

	static bool IsGold(Color c)
	{
		return c.GetHue() >= 36 && c.GetHue() <= 68 && Math.Max(c.R, Math.Max(c.G, c.B)) > 140 && c.R - c.B > 0.55 * c.R;
	}

	static Color Ramp(Color[] s, double t)
	{
		t = Math.Max(0, Math.Min(1, t));
		int n = s.Length - 1, i = Math.Min(n - 1, (int)(t * n));
		double f = t * n - i;
		return Color.FromArgb(255, (int)(s[i].R + (s[i + 1].R - s[i].R) * f), (int)(s[i].G + (s[i + 1].G - s[i].G) * f), (int)(s[i].B + (s[i + 1].B - s[i].B) * f));
	}

	static Dictionary<Point, Color> Recolor(Color[,] img, List<Point> mask)
	{
		var res = new Dictionary<Point, Color>();
		var wood = mask.Select(p => img[p.X, p.Y]).Where(c => !IsGold(c)).Select(c => (c.R + c.G + c.B) / 3.0).ToList();
		double lo = wood.Count > 0 ? wood.Min() : 0, hi = wood.Count > 0 ? wood.Max() : 255;
		foreach (var p in mask)
		{
			var c = img[p.X, p.Y];
			double lum = (c.R + c.G + c.B) / 3.0;
			Color n;
			if (IsGold(c)) n = Ramp(Band, (lum - 90) / 110);
			else
			{
				// se suaviza la veta de la madera y se anade un brillo en diagonal
				double t = lum > 25 ? 0.25 + 0.45 * (lum - lo) / Math.Max(1, hi - lo) : 0;
				int shine = ((p.X - p.Y) % 22 + 22) % 22;
				if (t > 0 && shine < 3) t += shine == 1 ? 0.22 : 0.12;
				n = Ramp(Body, t);
			}
			res[p] = Color.FromArgb(c.A, n.R, n.G, n.B);
		}
		return res;
	}

	public static string Run(string datPath, string sprPath, string otbPath, int[] closedIds, string previewPath, bool dryRun)
	{
		otb = Otb.Load(otbPath); dat = Dat.Load(datPath); spr = Spr.Load(sprPath);
		var log = new System.Text.StringBuilder();
		var refs = new[] { Reference(Vert, 0), Reference(Horiz, 0), Reference(Vert, 1), Reference(Horiz, 1) };
		var data = (byte[])dat.Data.Clone();
		var added = new List<byte[]>();
		var cache = new Dictionary<string, uint>();
		var sheets = new List<Tuple<int, Color[,], Color[,]>>();
		var done = new HashSet<int>();

		foreach (int closed in closedIds)
			for (int off = 0; off < 2; off++)
			{
				int id = closed + off;
				var t = Thing(id);
				if (t == null || t.Width != 2 || t.Height != 2 || t.PatX * t.PatY * t.PatZ != 1) { log.AppendLine(id + ": formato distinto, se salta"); continue; }
				if (!done.Add(t.Start)) continue;
				for (int ph = 0; ph < t.Phases; ph++)
				{
					var img = Compose(t, ph);
					// orientacion: la referencia (vertical u horizontal) con la que mas coincide
					var mask = new[] { refs[off * 2], refs[off * 2 + 1] }
						.Select(r => r.Where(kv => img[kv.Key.X, kv.Key.Y].ToArgb() == kv.Value).Select(kv => kv.Key).ToList())
						.OrderByDescending(m => m.Count).First();
					if (ph == 0) log.AppendLine(id + ": " + mask.Count + " pixeles de hoja");
					if (mask.Count < 150) continue;
					var changes = Recolor(img, mask);
					var after = (Color[,])img.Clone();
					foreach (var kv in changes) after[kv.Key.X, kv.Key.Y] = kv.Value;
					if (ph == 0) sheets.Add(Tuple.Create(id, img, after));

					var pending = new HashSet<Point>(changes.Keys);
					// cada pixel se cambia en la capa de arriba que lo pinta (la que se ve)
					for (int l = t.Layers - 1; l >= 0; l--)
						for (int hy = 0; hy < 2; hy++)
							for (int hx = 0; hx < 2; hx++)
							{
								int pos = Pos(t, ph, l, hx, hy);
								uint sid = dat.SpriteAt(pos);
								if (sid == 0) continue;
								var px = spr.Decode(sid);
								bool changed = false;
								for (int y = 0; y < 32; y++)
									for (int x = 0; x < 32; x++)
									{
										int i = (y * 32 + x) * 4;
										var p = new Point((1 - hx) * 32 + x, (1 - hy) * 32 + y);
										if (px[i + 3] == 0 || !pending.Remove(p)) continue;
										var n = changes[p];
										px[i] = n.R; px[i + 1] = n.G; px[i + 2] = n.B;
										changed = true;
									}
								if (!changed) continue;
								var encoded = Spr.Encode(px);
								string key = Convert.ToBase64String(encoded);
								uint newId;
								if (!cache.TryGetValue(key, out newId))
								{
									added.Add(encoded);
									newId = (uint)(spr.Count + added.Count);
									cache[key] = newId;
								}
								Array.Copy(BitConverter.GetBytes(newId), 0, data, pos, 4);
							}
				}
			}

		SaveSheet(sheets, previewPath);
		log.AppendLine("Puertas cambiadas: " + sheets.Count + " dibujos, sprites nuevos: " + added.Count);
		if (dryRun) return log + "Prueba OK (no se ha modificado nada).";

		// si el cliente tiene los archivos abiertos no se toca ninguno (los dos tienen que ir a la vez)
		using (new FileStream(datPath, FileMode.Open, FileAccess.ReadWrite, FileShare.None))
		using (new FileStream(sprPath, FileMode.Open, FileAccess.ReadWrite, FileShare.None)) { }
		string stamp = DateTime.Now.ToString("yyyyMMdd-HHmmss");
		File.Copy(datPath, datPath + ".bak-" + stamp);
		File.Copy(sprPath, sprPath + ".bak-" + stamp);
		spr.Save(sprPath + ".new", added);
		File.WriteAllBytes(datPath + ".new", data);
		Dat.Load(datPath + ".new");
		Spr.Load(sprPath + ".new").Decode((uint)(spr.Count + added.Count));
		File.Copy(sprPath + ".new", sprPath, true); File.Delete(sprPath + ".new");
		File.Copy(datPath + ".new", datPath, true); File.Delete(datPath + ".new");
		return log + "Guardado. Copias: *.bak-" + stamp;
	}

	// hoja de comprobacion: antes y despues de cada dibujo, en 4 columnas
	static void SaveSheet(List<Tuple<int, Color[,], Color[,]>> list, string path)
	{
		const int cols = 4, cw = 290, ch = 150;
		using (var bmp = new Bitmap(cols * cw, Math.Max(1, (list.Count + cols - 1) / cols) * ch))
		using (var g = Graphics.FromImage(bmp))
		using (var font = new Font("Arial", 11, FontStyle.Bold))
		{
			g.Clear(C(92, 108, 96));
			g.InterpolationMode = InterpolationMode.NearestNeighbor;
			g.PixelOffsetMode = PixelOffsetMode.Half;
			for (int n = 0; n < list.Count; n++)
			{
				int x0 = n % cols * cw, y0 = n / cols * ch;
				g.DrawString(list[n].Item1.ToString(), font, Brushes.White, x0 + 4, y0 + 2);
				var both = new[] { list[n].Item2, list[n].Item3 };
				for (int k = 0; k < 2; k++)
					using (var im = new Bitmap(64, 64))
					{
						for (int y = 0; y < 64; y++) for (int x = 0; x < 64; x++) im.SetPixel(x, y, both[k][x, y]);
						g.DrawImage(im, new Rectangle(x0 + 8 + k * 138, y0 + 18, 128, 128));
					}
			}
			bmp.Save(path);
		}
	}
}
