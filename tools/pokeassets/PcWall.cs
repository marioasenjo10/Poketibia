using System;
using System.Collections.Generic;
using System.Drawing;
using System.IO;

// PC para pegar a una pared por la izquierda: copia del PC capsula (47000) sin el brazo lateral y con
// el dibujo 12 px a la derecha, para que la pared no le tape el pie izquierdo. Crea el objeto 47001
// (Tibia.dat, Tibia.spr e items.otb). Ejecutar UNA vez.
//   Add-Type -Path Otb.cs,Things.cs,PcWall.cs -ReferencedAssemblies System.Drawing
//   [PcWall]::Run(dat, spr, otb, vistaPrevia.png, $true)   # $true = solo comprobar
public static class PcWall
{
	const int Source = 47000, Target = 47001, Shift = 12;

	public static string Run(string datPath, string sprPath, string otbPath, string previewPath, bool dryRun)
	{
		var otb = Otb.Load(otbPath); var dat = Dat.Load(datPath); var spr = Spr.Load(sprPath);
		if (otb.FindByServerId(Target) != null) throw new Exception("El objeto " + Target + " ya existe");
		var source = otb.FindByServerId(Source);
		var thing = dat.Items[source.ClientId];
		if (thing.Width != 2 || thing.Height != 2 || thing.SpritePositions.Count != 4) throw new Exception("El PC de origen no es 2x2 sencillo");

		// el dibujo entero de 64x64 (el sprite 0 es la casilla de abajo a la derecha)
		var art = new Color[64, 64];
		for (int hy = 0; hy < 2; hy++)
			for (int wx = 0; wx < 2; wx++)
			{
				var px = spr.Decode(dat.SpriteAt(thing.SpritePositions[hy * 2 + wx]));
				for (int y = 0; y < 32; y++)
					for (int x = 0; x < 32; x++)
					{
						int i = (y * 32 + x) * 4;
						art[(1 - wx) * 32 + x, (1 - hy) * 32 + y] = Color.FromArgb(px[i + 3], px[i], px[i + 1], px[i + 2]);
					}
			}

		// sin brazo: se borra lo que sobresale por la derecha del cuerpo y se cierra el contorno
		var line = art[19, 40];
		for (int y = 26; y <= 46; y++)
		{
			bool had = false;
			for (int x = 51; x < 64; x++)
			{
				if (art[x, y].A != 0) had = true;
				art[x, y] = Color.Empty;
			}
			if (had && art[50, y].A != 0) art[50, y] = line;
		}

		var moved = new Color[64, 64];
		for (int y = 0; y < 64; y++)
			for (int x = 0; x < 64; x++)
			{
				if (art[x, y].A == 0) continue;
				if (x + Shift > 63) throw new Exception("El dibujo se sale al moverlo");
				moved[x + Shift, y] = art[x, y];
			}

		using (var bmp = new Bitmap(64, 64))
		{
			for (int y = 0; y < 64; y++) for (int x = 0; x < 64; x++) bmp.SetPixel(x, y, moved[x, y]);
			bmp.Save(previewPath);
		}

		var added = new List<byte[]>();
		var ids = new List<uint>();
		for (int hy = 0; hy < 2; hy++)
			for (int wx = 0; wx < 2; wx++)
			{
				var px = new byte[32 * 32 * 4];
				bool empty = true;
				for (int y = 0; y < 32; y++)
					for (int x = 0; x < 32; x++)
					{
						var c = moved[(1 - wx) * 32 + x, (1 - hy) * 32 + y];
						if (c.A == 0) continue;
						int i = (y * 32 + x) * 4;
						px[i] = c.R; px[i + 1] = c.G; px[i + 2] = c.B; px[i + 3] = c.A;
						empty = false;
					}
				if (empty) { ids.Add(0); continue; }
				added.Add(Spr.Encode(px));
				ids.Add((uint)(spr.Count + added.Count));
			}

		int next = 0;
		var order = new Dictionary<int, uint>();
		for (int i = 0; i < 4; i++) order[thing.SpritePositions[i]] = ids[i];
		var entry = dat.CloneItem(source.ClientId, old => 0);
		foreach (var pos in thing.SpritePositions)
			Array.Copy(BitConverter.GetBytes(order[pos]), 0, entry, pos - thing.Start, 4);

		var item = source.Clone();
		item.ServerId = Target;
		next = dat.ItemCount + 1;
		item.ClientId = next;
		otb.Items.Add(item);

		var log = "PC " + Target + " -> id de cliente " + next + ", sprites nuevos " + added.Count;
		if (dryRun) return log + ". Prueba OK (no se ha modificado nada).";

		using (new FileStream(datPath, FileMode.Open, FileAccess.ReadWrite, FileShare.None))
		using (new FileStream(sprPath, FileMode.Open, FileAccess.ReadWrite, FileShare.None)) { }
		string stamp = DateTime.Now.ToString("yyyyMMdd-HHmmss");
		foreach (var f in new[] { datPath, sprPath, otbPath }) File.Copy(f, f + ".bak-" + stamp);
		spr.Save(sprPath + ".new", added);
		dat.Save(datPath + ".new", new List<byte[]> { entry });
		otb.Save(otbPath + ".new");
		Dat.Load(datPath + ".new");
		Spr.Load(sprPath + ".new").Decode((uint)(spr.Count + added.Count));
		if (Otb.Load(otbPath + ".new").FindByServerId(Target) == null) throw new Exception("items.otb no se ha guardado bien");
		foreach (var f in new[] { sprPath, datPath, otbPath }) { File.Copy(f + ".new", f, true); File.Delete(f + ".new"); }
		return log + ". Guardado. Copias: *.bak-" + stamp;
	}
}
