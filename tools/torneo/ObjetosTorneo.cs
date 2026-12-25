using System;
using System.Collections.Generic;
using System.Drawing;
using System.IO;

// Anade los objetos del salon de torneos (mesas de duelo, butacas, pantalla, carta gigante...) a Tibia.dat, Tibia.spr e
// items.otb a partir de objetos.txt ("id png ancho alto noSePisa porEncima luz color", tamano en casillas).
// Todos son fijos. Si ya estan puestos no hace nada. Usa Otb.cs y Things.cs de tools/pokeassets.
public static class TorneoItems
{
	static void U16(List<byte> b, int v) { b.Add((byte)(v & 255)); b.Add((byte)(v >> 8)); }

	public static string Run(string datPath, string sprPath, string otbPath, string planPath, string pngDir, bool dryRun)
	{
		var otb = Otb.Load(otbPath); var dat = Dat.Load(datPath); var spr = Spr.Load(sprPath);
		var plan = File.ReadAllLines(planPath);
		int present = 0, total = 0;
		foreach (var line in plan)
		{
			if (line.Trim() == "") continue;
			total++;
			if (otb.FindByServerId(int.Parse(line.Split(' ')[0])) != null) present++;
		}
		if (present == total) return "Los " + total + " objetos ya estaban puestos: no se ha tocado nada.";
		if (present > 0) throw new Exception("Hay " + present + " de " + total + " objetos ya puestos: restaura antes las copias");
		// el dibujo mas alto que usa el .dat tiene que existir en el .spr: si no, no son pareja
		uint top = 0;
		foreach (var t in dat.Items.Values) foreach (int p in t.SpritePositions) if (dat.SpriteAt(p) > top) top = dat.SpriteAt(p);
		if (top > spr.Count) throw new Exception("Tibia.dat y Tibia.spr no son pareja (" + top + " > " + spr.Count + ")");

		var ground = otb.FindByServerId(351);
		var sprites = new List<byte[]>();
		var entries = new List<byte[]>();
		var items = new List<OtbItem>();
		int lastId = 0;
		foreach (var line in plan)
		{
			if (line.Trim() == "") continue;
			var f = line.Split(' ');
			int id = int.Parse(f[0]), w = int.Parse(f[2]), h = int.Parse(f[3]), light = int.Parse(f[6]), color = int.Parse(f[7]);
			bool blocked = f[4] == "1", above = f[5] == "1";
			var b = new List<byte>();
			if (above) b.Add(3);
			if (blocked) b.Add(12);
			b.Add(13);
			if (blocked) b.Add(15);
			if (light > 0) { b.Add(22); U16(b, light); U16(b, color); }
			b.Add(0xFF);
			b.Add((byte)w); b.Add((byte)h);
			if (w > 1 || h > 1) b.Add((byte)Math.Min(255, Math.Max(w, h) * 32));
			b.AddRange(new byte[] { 1, 1, 1, 1, 1 });
			using (var img = new Bitmap(Path.Combine(pngDir, f[1])))
			{
				if (img.Width != w * 32 || img.Height != h * 32) throw new Exception(f[1] + ": tamano inesperado");
				for (int j = 0; j < h; j++)
					for (int i = 0; i < w; i++)
					{
						var px = new byte[4096];
						bool empty = true;
						for (int y = 0; y < 32; y++)
							for (int x = 0; x < 32; x++)
							{
								var c = img.GetPixel((w - 1 - i) * 32 + x, (h - 1 - j) * 32 + y);
								if (c.A == 0) continue;
								int k = (y * 32 + x) * 4;
								px[k] = c.R; px[k + 1] = c.G; px[k + 2] = c.B; px[k + 3] = c.A;
								empty = false;
							}
						uint n = 0;
						if (!empty) { sprites.Add(Spr.Encode(px)); n = (uint)(spr.Count + sprites.Count); }
						b.AddRange(BitConverter.GetBytes(n));
					}
			}
			entries.Add(b.ToArray());
			var item = ground.Clone();
			item.ServerId = id;
			item.ClientId = dat.ItemCount + entries.Count;
			item.Group = 0;
			item.Flags = blocked ? 5u : 0u;                      // no se pisa y el camino no pasa
			item.Attrs.RemoveAll(a => a.Key == 20);               // la velocidad es cosa de los suelos
			if (above)
			{
				// el servidor tiene que saber que va por encima: si no, su orden y el del cliente no coinciden y el
				// personaje se queda clavado al pasar por debajo
				item.Flags |= 1u << 13;
				item.Attrs.RemoveAll(a => a.Key == 43);
				item.Attrs.Add(new KeyValuePair<byte, byte[]>(43, new byte[] { 3 }));
			}
			items.Add(item);
			lastId = id;
		}
		string log = items.Count + " objetos y " + sprites.Count + " dibujos nuevos";
		if (dryRun) return log + ". Prueba OK (no se ha modificado nada).";

		otb.Items.AddRange(items);
		// si el cliente o el servidor los tienen abiertos, para aqui
		using (new FileStream(datPath, FileMode.Open, FileAccess.ReadWrite, FileShare.None))
		using (new FileStream(sprPath, FileMode.Open, FileAccess.ReadWrite, FileShare.None)) { }
		dat.Save(datPath + ".new", entries);
		spr.Save(sprPath + ".new", sprites);
		otb.Save(otbPath + ".new");
		if (Dat.Load(datPath + ".new").ItemCount != dat.ItemCount + entries.Count) throw new Exception("Tibia.dat no se ha guardado bien");
		var check = Spr.Load(sprPath + ".new");
		if (check.Count != spr.Count + sprites.Count) throw new Exception("Tibia.spr no se ha guardado bien");
		for (int i = 0; i < sprites.Count; i++) check.Decode((uint)(spr.Count + 1 + i));
		for (uint n = 1; n <= spr.Count; n += 9973)
		{
			var a = spr.Decode(n); var c = check.Decode(n);
			for (int i = 0; i < a.Length; i++) if (a[i] != c[i]) throw new Exception("El dibujo " + n + " ha cambiado");
		}
		if (Otb.Load(otbPath + ".new").FindByServerId(lastId) == null) throw new Exception("items.otb no se ha guardado bien");
		string stamp = DateTime.Now.ToString("yyyyMMdd-HHmmss");
		foreach (var f in new[] { datPath, sprPath, otbPath }) File.Copy(f, f + ".bak-" + stamp);
		foreach (var f in new[] { sprPath, datPath, otbPath }) { File.Copy(f + ".new", f, true); File.Delete(f + ".new"); }
		return log + ". Guardado. Copias: *.bak-" + stamp;
	}
}
