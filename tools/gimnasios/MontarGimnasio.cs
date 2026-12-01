using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Text;

// Crea las casillas de un gimnasio (Brock, Misty) (Tibia.dat, Tibia.spr e items.otb) a partir del plan que escribe
// gimnasio_ampliado.py: las capas se pintan en orden en un lienzo y de el se corta
//   - un suelo por cada casilla de "cell" (las marcadas con 1 no se pisan; no cortan ataques a distancia);
//   - si el plan lleva "over", el estandarte (el de Brock), que va ENCIMA de la pared: un solo objeto fijo de 4x2 casillas (en trozos sueltos
//     la pared de la casilla siguiente los tapaba); lo que cae sobre un suelo se pinta en el.
// Escribe en outPath una linea "x y suelo|encima id" (casillas del lienzo). Si los ids ya existen, no hace nada.
public static class GymItems
{
	const byte END = 0xFF;
	const int BannerW = 4, BannerH = 2, BannerX = 12, BannerY = 1;   // casilla ancla, en el lienzo

	static byte[] DatEntry(bool ground, bool blocked, int minimap, uint sprite)
	{
		var b = new List<byte>();
		if (ground) { b.Add(0x00); b.Add(150); b.Add(0); }     // suelo, velocidad 150
		if (blocked) b.Add(12);                                 // no se pisa
		if (!ground) b.Add(13);                                 // no se mueve
		if (blocked) b.Add(15);                                 // el camino no pasa por aqui
		if (ground) { b.Add(29); b.Add((byte)minimap); b.Add(0); b.Add(31); }
		b.Add(END);
		b.AddRange(new byte[] { 1, 1, 1, 1, 1, 1, 1 });
		b.AddRange(BitConverter.GetBytes(sprite));
		return b.ToArray();
	}

	// copia de un objeto del juego para decorar: mismo dibujo (con su animacion, luz y desplazamiento), pero fijo:
	// no se coge ni se mueve. Las casillas las bloquea el suelo de debajo.
	static byte[] DecorEntry(Dat dat, DatThing t)
	{
		var res = new List<byte>();
		int p = t.Start;
		while (true)
		{
			int start = p;
			byte a = dat.Data[p++];
			if (a == END) break;
			switch (a)
			{
				case 0: case 8: case 9: case 26: case 29: case 30: case 33: case 35: p += 2; break;
				case 22: case 25: p += 4; break;
				case 34: p += 6; p += 2 + (dat.Data[p] | (dat.Data[p + 1] << 8)); p += 4; break;
			}
			if (a == 22 || a == 25)                              // luz y desplazamiento
				for (int i = start; i < p; i++) res.Add(dat.Data[i]);
		}
		res.Insert(0, 13);                                       // no se mueve (va el primero: orden de atributos)
		res.Add(END);
		for (int i = p; i < t.End; i++) res.Add(dat.Data[i]);
		return res.ToArray();
	}

	static byte[] Cut(Bitmap canvas, int x, int y, out bool empty)
	{
		var px = new byte[32 * 32 * 4];
		empty = true;
		for (int j = 0; j < 32; j++)
			for (int i = 0; i < 32; i++)
			{
				var c = canvas.GetPixel(x * 32 + i, y * 32 + j);
				if (c.A == 0) continue;
				int k = (j * 32 + i) * 4;
				px[k] = c.R; px[k + 1] = c.G; px[k + 2] = c.B; px[k + 3] = c.A;
				empty = false;
			}
		return px;
	}

	public static string Run(string datPath, string sprPath, string otbPath, string planPath, string outPath, int firstId, bool dryRun)
	{
		var otb = Otb.Load(otbPath); var dat = Dat.Load(datPath); var spr = Spr.Load(sprPath);
		var plan = File.ReadAllLines(planPath);
		var cells = new List<int[]>();
		var decor = new List<int[]>();
		bool banner = Array.Exists(plan, l => l.StartsWith("over "));
		var floor = new Bitmap(20 * 32, 18 * 32, PixelFormat.Format32bppArgb);
		var over = new Bitmap(20 * 32, 18 * 32, PixelFormat.Format32bppArgb);
		foreach (var line in plan)
		{
			var f = line.Split(new[] { ' ' }, 4);
			if (f[0] == "decor") { var d = line.Split(' '); decor.Add(new[] { int.Parse(d[1]), int.Parse(d[2]), int.Parse(d[3]) }); continue; }
			if (f[0] == "cell") { var c = line.Split(' '); cells.Add(new[] { int.Parse(c[1]), int.Parse(c[2]), int.Parse(c[3]) }); continue; }
			using (var picture = Image.FromFile(f[3]))
			using (var g = Graphics.FromImage(f[0] == "over" ? over : floor))
				g.DrawImage(picture, int.Parse(f[1]), int.Parse(f[2]), picture.Width, picture.Height);
		}
		var floorCells = new HashSet<int>();
		foreach (var c in cells) floorCells.Add(c[1] * 100 + c[0]);
		// el trozo del estandarte que cae sobre el suelo se pinta en el
		using (var g = Graphics.FromImage(floor))
			foreach (var c in cells)
			{
				var area = new Rectangle(c[0] * 32, c[1] * 32, 32, 32);
				g.DrawImage(over, area, area, GraphicsUnit.Pixel);
			}

		var sprites = new List<byte[]>();
		var entries = new List<byte[]>();
		var lines = new List<string>();
		var ground = otb.FindByServerId(351);
		var newItems = new List<OtbItem>();
		int blockedCount = 0, overCount = 0;
		Action<int, int, string, byte[], bool> add = delegate (int x, int y, string kind, byte[] px, bool blocked)
		{
			int id = firstId + newItems.Count;
			if (otb.FindByServerId(id) != null) throw new Exception("El objeto " + id + " ya existe: restaura antes las copias");
			sprites.Add(Spr.Encode(px));
			bool isGround = kind == "suelo";
			entries.Add(DatEntry(isGround, blocked, blocked ? 86 : 129, (uint)(spr.Count + sprites.Count)));
			var item = ground.Clone();
			item.ServerId = id;
			item.ClientId = dat.ItemCount + entries.Count;
			if (isGround) item.Flags = blocked ? (ground.Flags | 1u | 4u) : ground.Flags;
			else
			{
				item.Group = 0;
				item.Flags = 0;
				item.Attrs.RemoveAll(a => a.Key == 20);          // la velocidad es cosa de los suelos
			}
			newItems.Add(item);
			lines.Add(x + " " + y + " " + kind + " " + id);
		};
		foreach (var c in cells)
		{
			bool empty;
			var px = Cut(floor, c[0], c[1], out empty);
			for (int k = 0; k < 1024; k++)
				if (px[k * 4 + 3] != 255) throw new Exception("La casilla " + c[0] + "," + c[1] + " tiene huecos en el suelo");
			add(c[0], c[1], "suelo", px, c[2] == 1);
			if (c[2] == 1) blockedCount++;
		}
		// el estandarte: una sola pieza de BannerW x BannerH, anclada en la casilla de abajo a la derecha
		if (banner)
		{
			var bannerCells = new byte[BannerW * BannerH][];
			for (int y = 0; y < 18; y++)
				for (int x = 0; x < 20; x++)
				{
					if (floorCells.Contains(y * 100 + x)) continue;
					bool empty;
					var px = Cut(over, x, y, out empty);
					if (empty) continue;
					int w = BannerX - x, h = BannerY - y;
					if (w < 0 || w >= BannerW || h < 0 || h >= BannerH) throw new Exception("El estandarte se sale de su pieza en " + x + "," + y);
					bannerCells[h * BannerW + w] = px;
					overCount++;
				}
			{
				var ids = new byte[BannerW * BannerH * 4];
				for (int i = 0; i < bannerCells.Length; i++)
				{
					if (bannerCells[i] == null) continue;
					sprites.Add(Spr.Encode(bannerCells[i]));
					Array.Copy(BitConverter.GetBytes((uint)(spr.Count + sprites.Count)), 0, ids, i * 4, 4);
				}
				// objeto que no se mueve; ancho, alto, tamano exacto, 1 capa, sin patrones, 1 fase
				var entry = new List<byte> { 13, END, BannerW, BannerH, BannerW * 32, 1, 1, 1, 1, 1 };
				entry.AddRange(ids);
				entries.Add(entry.ToArray());
				int id = firstId + newItems.Count;
				if (otb.FindByServerId(id) != null) throw new Exception("El objeto " + id + " ya existe: restaura antes las copias");
				var item = ground.Clone();
				item.ServerId = id;
				item.ClientId = dat.ItemCount + entries.Count;
				item.Group = 0;
				item.Flags = 0;
				item.Attrs.RemoveAll(a => a.Key == 20);
				newItems.Add(item);
				lines.Add(BannerX + " " + BannerY + " encima " + id);
			}
		}

		// adornos del juego: un objeto fijo por cada dibujo distinto
		var copies = new Dictionary<int, int>();
		foreach (var d in decor)
		{
			int id;
			if (!copies.TryGetValue(d[2], out id))
			{
				var original = otb.FindByServerId(d[2]);
				if (original == null) throw new Exception("No existe el objeto " + d[2]);
				id = firstId + newItems.Count;
				if (otb.FindByServerId(id) != null) throw new Exception("El objeto " + id + " ya existe: restaura antes las copias");
				entries.Add(DecorEntry(dat, dat.Items[original.ClientId]));
				var item = ground.Clone();
				item.ServerId = id;
				item.ClientId = dat.ItemCount + entries.Count;
				item.Group = 0;
				// la marca de animado (1<<24) tiene que coincidir con el dibujo: con ella el servidor manda un byte mas por
				// objeto y el cliente lo espera. Si no coinciden, el cliente no puede leer el mapa
				item.Flags = original.Flags & (1u << 24);
				bool animated = dat.Items[original.ClientId].Phases > 1;
				if (animated != (item.Flags != 0)) throw new Exception("El objeto " + d[2] + ": animado en el dibujo y en items.otb no coinciden");
				item.Attrs.RemoveAll(a => a.Key == 20);
				newItems.Add(item);
				copies[d[2]] = id;
			}
			lines.Add(d[0] + " " + d[1] + " encima " + id);
		}

		var log = string.Format("{0} suelos ({1} que no se pisan){2}: objetos {3}-{4}", cells.Count, blockedCount,
			banner ? " y el estandarte (" + overCount + " casillas)" : "", firstId, firstId + newItems.Count - 1);
		if (dryRun) return log + ". Prueba OK (no se ha modificado nada).";

		otb.Items.AddRange(newItems);
		using (new FileStream(datPath, FileMode.Open, FileAccess.ReadWrite, FileShare.None))
		using (new FileStream(sprPath, FileMode.Open, FileAccess.ReadWrite, FileShare.None)) { }
		string stamp = DateTime.Now.ToString("yyyyMMdd-HHmmss");
		foreach (var f in new[] { datPath, sprPath, otbPath }) File.Copy(f, f + ".bak-" + stamp);
		spr.Save(sprPath + ".new", sprites);
		dat.Save(datPath + ".new", entries);
		otb.Save(otbPath + ".new");
		if (Dat.Load(datPath + ".new").ItemCount != dat.ItemCount + entries.Count) throw new Exception("Tibia.dat no se ha guardado bien");
		Spr.Load(sprPath + ".new").Decode((uint)(spr.Count + sprites.Count));
		if (Otb.Load(otbPath + ".new").FindByServerId(firstId + newItems.Count - 1) == null) throw new Exception("items.otb no se ha guardado bien");
		foreach (var f in new[] { sprPath, datPath, otbPath }) { File.Copy(f + ".new", f, true); File.Delete(f + ".new"); }
		File.WriteAllLines(outPath, lines.ToArray());
		return log + ". Guardado. Copias: *.bak-" + stamp;
	}
}
