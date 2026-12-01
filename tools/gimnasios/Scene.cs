using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Globalization;
using System.IO;

// Dibuja una escena con los graficos del juego. Fichero de entrada, una orden por linea:
//   size <ancho> <alto>            (en casillas)
//   img <x> <y> <fichero>          (imagen a 32 px por casilla, sobre los suelos y bajo los objetos)
//   grid | block <x> <y>             (cuadricula y casillas que no se pueden pisar, encima de todo)
//   bg <x> <y> <ancho> <alto> <fichero>   (recorte de una imagen, en sus pixeles, que llena el dibujo)
//   t <x> <y> <idServidor> ...     (objetos de abajo arriba)
//   line <x0> <y0> <x1> <y1>      (campo de combate, en pixeles) | circle <cx> <cy> <radio> | dot <cx> <cy> <radio>
//   c <x> <y> <looktype> <dir> <nombre>   (dir: 0 norte, 1 este, 2 sur, 3 oeste)
// Hoja de muestras: Sheet(...) dibuja cada id de servidor con su numero debajo.
public static class Scene
{
	static Dat dat; static Spr spr; static Dictionary<int, int> map;
	static Dictionary<uint, Bitmap> cache = new Dictionary<uint, Bitmap>();

	public static void Init(string datPath, string sprPath, string otbPath)
	{
		dat = Dat.Load(datPath);
		spr = Spr.Load(sprPath);
		map = new Dictionary<int, int>();
		foreach (var it in Otb.Load(otbPath).Items) if (it.ServerId > 0) map[it.ServerId] = it.ClientId;
	}

	static Bitmap Tile(uint id)
	{
		Bitmap b;
		if (cache.TryGetValue(id, out b)) return b;
		var px = spr.Decode(id);
		b = new Bitmap(32, 32, PixelFormat.Format32bppArgb);
		for (int y = 0; y < 32; y++)
			for (int x = 0; x < 32; x++)
			{
				int i = (y * 32 + x) * 4;
				b.SetPixel(x, y, Color.FromArgb(px[i + 3], px[i], px[i + 1], px[i + 2]));
			}
		cache[id] = b;
		return b;
	}

	// desplazamiento (atributo 25 del dat) y elevacion (26)
	static void Offsets(DatThing t, out int dx, out int dy, out int elev)
	{
		dx = 0; dy = 0; elev = 0;
		int p = t.Start;
		var d = dat.Data;
		while (true)
		{
			byte a = d[p++];
			if (a == 0xFF) return;
			if (a == 25) { dx = d[p] | (d[p + 1] << 8); dy = d[p + 2] | (d[p + 3] << 8); }
			if (a == 26) elev = d[p] | (d[p + 1] << 8);
			switch (a)
			{
				case 0: case 8: case 9: case 26: case 29: case 30: case 33: case 35: p += 2; break;
				case 22: case 25: p += 4; break;
				case 34: p += 6; p += 2 + (d[p] | (d[p + 1] << 8)); p += 4; break;
			}
		}
	}

	// anclado abajo a la derecha en la casilla, como lo hace el cliente
	static void DrawThing(Graphics g, DatThing t, int sx, int sy, int pat_x, int pat_y, int elevation)
	{
		int dx, dy, e;
		Offsets(t, out dx, out dy, out e);
		int px = pat_x % t.PatX, py = pat_y % t.PatY;
		int perFrame = t.Width * t.Height * t.Layers;
		int start = (py * t.PatX + px) * perFrame;
		for (int h = 0; h < t.Height; h++)
			for (int w = 0; w < t.Width; w++)
			{
				uint id = dat.SpriteAt(t.SpritePositions[start + h * t.Width + w]);
				if (id != 0) g.DrawImage(Tile(id), sx - w * 32 - dx - elevation, sy - h * 32 - dy - elevation, 32, 32);
			}
	}

	static Graphics Canvas(Bitmap b)
	{
		var g = Graphics.FromImage(b);
		g.InterpolationMode = InterpolationMode.NearestNeighbor;
		g.PixelOffsetMode = PixelOffsetMode.Half;
		return g;
	}

	static void Save(Bitmap src, string path, int scale)
	{
		using (var big = new Bitmap(src.Width * scale, src.Height * scale))
		using (var g = Canvas(big))
		{
			g.DrawImage(src, 0, 0, big.Width, big.Height);
			big.Save(path, ImageFormat.Png);
		}
	}

	public static string Render(string scenePath, string outPath, int scale)
	{
		var tiles = new SortedDictionary<int, List<int>>();
		var creatures = new Dictionary<int, string[]>();
		int W = 0, H = 0, missing = 0;
		var marks = new List<string[]>();
		var pictures = new List<string[]>();
		var overs = new List<string[]>();
		string[] bg = null;
		var overlay = new List<string[]>();
		foreach (var line in File.ReadAllLines(scenePath))
		{
			var f = line.Split(' ');
			if (f[0] == "size") { W = int.Parse(f[1]); H = int.Parse(f[2]); continue; }
			if (f[0] == "t")
			{
				int key = int.Parse(f[2]) * 1000 + int.Parse(f[1]);
				var list = new List<int>();
				for (int i = 3; i < f.Length; i++) list.Add(int.Parse(f[i]));
				tiles[key] = list;
			}
			if (f[0] == "bg") bg = f;
			if (f[0] == "grid" || f[0] == "block") overlay.Add(f);
			if (f[0] == "img") pictures.Add(f);
			if (f[0] == "over") overs.Add(f);
			if (f[0] == "line" || f[0] == "circle" || f[0] == "dot") marks.Add(f);
			if (f[0] == "c") creatures[int.Parse(f[2]) * 1000 + int.Parse(f[1])] = f;
		}
		using (var bmp = new Bitmap(W * 32, H * 32, PixelFormat.Format32bppArgb))
		using (var g = Canvas(bmp))
		{
			g.Clear(Color.FromArgb(104, 104, 104));
			if (bg != null)
				using (var img = Image.FromFile(bg[5]))
				{
					g.InterpolationMode = InterpolationMode.HighQualityBicubic;
					g.DrawImage(img, new Rectangle(0, 0, W * 32, H * 32), new Rectangle(int.Parse(bg[1]), int.Parse(bg[2]), int.Parse(bg[3]), int.Parse(bg[4])), GraphicsUnit.Pixel);
					g.InterpolationMode = InterpolationMode.NearestNeighbor;
				}
			// primero todos los suelos y bordes, luego el resto fila a fila
			for (int pass = 0; pass < 2; pass++)
			{
				if (pass == 1)
					foreach (var m in pictures)
						using (var picture = Image.FromFile(m[3]))
							g.DrawImage(picture, (int)(double.Parse(m[1], CultureInfo.InvariantCulture) * 32), (int)(double.Parse(m[2], CultureInfo.InvariantCulture) * 32), picture.Width, picture.Height);
				if (pass == 1)
					using (var pen = new Pen(Color.FromArgb(225, 244, 240, 228), 4))
					using (var brush = new SolidBrush(pen.Color))
						foreach (var m in marks)
						{
							int a = int.Parse(m[1]), b = int.Parse(m[2]), c = int.Parse(m[3]);
							if (m[0] == "line") g.DrawLine(pen, a, b, c, int.Parse(m[4]));
							else if (m[0] == "circle") g.DrawEllipse(pen, a - c, b - c, c * 2, c * 2);
							else g.FillEllipse(brush, a - c, b - c, c * 2, c * 2);
						}
				for (int y = 0; y < H + 2; y++)
					for (int x = 0; x < W + 2; x++)
					{
						List<int> list;
						int key = y * 1000 + x, elevation = 0;
						if (tiles.TryGetValue(key, out list))
						{
							var ordered = new List<DatThing>();
							for (int prio = 0; prio < 6; prio++)
								foreach (var sid in list)
								{
									int cid;
									if (!map.TryGetValue(sid, out cid) || !dat.Items.ContainsKey(cid)) { if (prio == 0 && pass == 0) missing++; continue; }
									var t = dat.Items[cid];
									int order = t.Priority == 5 ? 3 : t.Priority == 3 ? 5 : t.Priority;
									if (order == prio) ordered.Add(t);
								}
							foreach (var t in ordered)
							{
								bool flat = t.Priority <= 1;
								if (flat != (pass == 0)) continue;
								DrawThing(g, t, x * 32, y * 32, x, y, elevation);
								int dx, dy, e; Offsets(t, out dx, out dy, out e);
								elevation = Math.Min(24, elevation + e);
							}
						}
						string[] c;
						if (pass == 1 && creatures.TryGetValue(key, out c))
						{
							var t = dat.Creatures[int.Parse(c[3])];
							DrawThing(g, t, x * 32 - 8, y * 32 - 8, int.Parse(c[4]), 0, 0);
						}
					}
			}
			using (var font = new Font("Verdana", 7, FontStyle.Bold))
				foreach (var c in creatures.Values)
				{
					if (c.Length < 6) continue;
					string name = c[5].Replace('_', ' ');
					int x = int.Parse(c[1]) * 32, y = int.Parse(c[2]) * 32 - 26;
					var size = g.MeasureString(name, font);
					g.DrawString(name, font, Brushes.Black, x + 9 - size.Width / 2, y + 1);
					g.DrawString(name, font, Brushes.LawnGreen, x + 8 - size.Width / 2, y);
				}
			using (var og = Canvas(bmp))
				foreach (var m in overs)
					using (var picture = Image.FromFile(m[3]))
						og.DrawImage(picture, (int)(double.Parse(m[1], CultureInfo.InvariantCulture) * 32), (int)(double.Parse(m[2], CultureInfo.InvariantCulture) * 32), picture.Width, picture.Height);
			// cuadricula y bloqueos: se dibujan al doble para que los numeros se lean
			using (var big = new Bitmap(bmp.Width * scale, bmp.Height * scale))
			{
				using (var o = Canvas(big))
				{
					o.DrawImage(bmp, 0, 0, big.Width, big.Height);
					int s = 32 * scale;
					foreach (var m in overlay)
						if (m[0] == "block")
							using (var red = new SolidBrush(Color.FromArgb(95, 235, 40, 40)))
								o.FillRectangle(red, int.Parse(m[1]) * s, int.Parse(m[2]) * s, s, s);
					if (overlay.Exists(m => m[0] == "grid"))
						using (var pen = new Pen(Color.FromArgb(110, 255, 255, 255), 1))
						using (var font = new Font("Verdana", 8))
						{
							for (int x = 0; x < W; x++) { o.DrawLine(pen, x * s, 0, x * s, big.Height); o.DrawString(x.ToString(), font, Brushes.Yellow, x * s + 2, 1); }
							for (int y = 0; y < H; y++) { o.DrawLine(pen, 0, y * s, big.Width, y * s); o.DrawString(y.ToString(), font, Brushes.Yellow, 1, y * s + 14); }
						}
				}
				big.Save(outPath, ImageFormat.Png);
			}
		}
		return "objetos sin dibujo: " + missing;
	}

	public static void Sheet(int[] ids, string outPath, int cols)
	{
		int cell = 72, rows = (ids.Length + cols - 1) / cols;
		using (var bmp = new Bitmap(cols * cell, rows * (cell + 12)))
		using (var g = Canvas(bmp))
		using (var font = new Font("Verdana", 7))
		{
			g.Clear(Color.FromArgb(40, 44, 52));
			for (int k = 0; k < ids.Length; k++)
			{
				int ox = (k % cols) * cell, oy = (k / cols) * (cell + 12);
				int cid;
				if (map.TryGetValue(ids[k], out cid) && dat.Items.ContainsKey(cid))
				{
					var t = dat.Items[cid];
					if (t.Priority <= 1)
						for (int yy = 0; yy < 2; yy++)
							for (int xx = 0; xx < 2; xx++) DrawThing(g, t, ox + 4 + xx * 32, oy + 4 + yy * 32, xx, yy, 0);
					else DrawThing(g, t, ox + 36, oy + 36, 0, 0, 0);
				}
				g.DrawString(ids[k].ToString(), font, Brushes.White, ox + 4, oy + cell - 2);
			}
			bmp.Save(outPath, ImageFormat.Png);
		}
	}
}
