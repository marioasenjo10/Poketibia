using System;
using System.Collections.Generic;
using System.Drawing;
using System.IO;

// Pone una criatura (Pokemon) en lienzo de 64x64 (2x2 casillas) desde una tira PNG con todos sus dibujos
// en fila (fase > direccion: arriba, derecha, abajo, izquierda). La casilla que pisa es el cuadrante de
// abajo a la derecha; el resto sobresale hacia arriba y a la izquierda. No pisa sprites: anade nuevos.
//   Add-Type -Path Otb.cs,Things.cs,CreatureBig.cs -ReferencedAssemblies System.Drawing
//   [CreatureBig]::Run(dat, spr, lookType, tira.png, $true)   # $true = solo comprobar
public static class CreatureBig
{
	public static string Run(string datPath, string sprPath, int lookType, string stripPath, bool dryRun)
	{
		var dat = Dat.Load(datPath); var spr = Spr.Load(sprPath);
		var thing = dat.Creatures[lookType];
		int frames = thing.SpritePositions.Count / (thing.Width * thing.Height);
		if (thing.Layers != 1 || thing.PatX != 4 || thing.PatY != 1 || thing.PatZ != 1 || frames % 4 != 0)
			throw new Exception("Solo criaturas de una capa y 4 direcciones");

		var added = new List<byte[]>();
		var ids = new List<uint>();      // en el orden del .dat: por dibujo, filas de abajo arriba y de derecha a izquierda
		var wanted = new List<byte[]>();
		using (var strip = new Bitmap(stripPath))
		{
			if (strip.Width != frames * 64 || strip.Height != 64) throw new Exception("La tira debe medir " + frames * 64 + "x64");
			for (int n = 0; n < frames; n++)
				for (int hy = 0; hy < 2; hy++)
					for (int wx = 0; wx < 2; wx++)
					{
						var px = new byte[32 * 32 * 4];
						bool empty = true;
						for (int y = 0; y < 32; y++)
							for (int x = 0; x < 32; x++)
							{
								var c = strip.GetPixel(n * 64 + (1 - wx) * 32 + x, (1 - hy) * 32 + y);
								if (c.A < 12) continue;
								int i = (y * 32 + x) * 4;
								px[i] = c.R; px[i + 1] = c.G; px[i + 2] = c.B; px[i + 3] = c.A;
								empty = false;
							}
						wanted.Add(px);
						if (empty) { ids.Add(0); continue; }
						added.Add(Spr.Encode(px));
						ids.Add((uint)(spr.Count + added.Count));
					}
		}

		// la entrada nueva: los mismos atributos y animacion, con 2x2 casillas y 4 veces mas dibujos
		var d = dat.Data;
		var entry = new MemoryStream();
		int p = thing.Start, done = 0;
		// los atributos acaban en 0xFF; detras va el numero de grupos de animacion
		int attrsEnd = FindGroups(dat, thing);
		entry.Write(d, p, attrsEnd - p); p = attrsEnd;
		int groups = d[p++]; entry.WriteByte((byte)groups);
		for (int g = 0; g < groups; g++)
		{
			entry.WriteByte(d[p++]);                       // tipo de grupo
			int w = d[p++], h = d[p++];
			if (w > 1 || h > 1) p++;                       // tamano exacto antiguo
			entry.WriteByte(2); entry.WriteByte(2); entry.WriteByte(64);
			int layers = d[p], patx = d[p + 1], paty = d[p + 2], patz = d[p + 3], phases = d[p + 4];
			entry.Write(d, p, 5); p += 5;
			if (phases > 1) { entry.Write(d, p, 6 + phases * 8); p += 6 + phases * 8; }
			p += w * h * layers * patx * paty * patz * phases * 4;
			for (int k = 0; k < layers * patx * paty * patz * phases * 4; k++)
				entry.Write(BitConverter.GetBytes(ids[done++]), 0, 4);
		}
		if (p != thing.End || done != ids.Count) throw new Exception("La entrada de la criatura no cuadra");

		var data = new MemoryStream();
		data.Write(d, 0, thing.Start);
		var bytes = entry.ToArray();
		data.Write(bytes, 0, bytes.Length);
		data.Write(d, thing.End, d.Length - thing.End);

		var log = "criatura " + lookType + ": " + frames + " dibujos de 64x64, " + added.Count + " sprites nuevos";
		string tmpDat = Path.GetTempFileName();
		File.WriteAllBytes(tmpDat, data.ToArray());
		var check = Dat.Load(tmpDat);   // el .dat entero se tiene que poder leer
		var t2 = check.Creatures[lookType];
		if (t2.Width != 2 || t2.Height != 2 || t2.SpritePositions.Count != ids.Count || check.Missiles.Count != dat.Missiles.Count)
			throw new Exception("El Tibia.dat nuevo no se lee bien");
		File.Delete(tmpDat);
		if (dryRun) return log + ". Prueba OK (no se ha modificado nada).";

		using (new FileStream(datPath, FileMode.Open, FileAccess.ReadWrite, FileShare.None))
		using (new FileStream(sprPath, FileMode.Open, FileAccess.ReadWrite, FileShare.None)) { }
		string stamp = DateTime.Now.ToString("yyyyMMdd-HHmmss");
		File.Copy(datPath, datPath + ".bak-" + stamp);
		File.Copy(sprPath, sprPath + ".bak-" + stamp);
		spr.Save(sprPath + ".new", added);
		File.WriteAllBytes(datPath + ".new", data.ToArray());
		File.Copy(sprPath + ".new", sprPath, true); File.Delete(sprPath + ".new");
		File.Copy(datPath + ".new", datPath, true); File.Delete(datPath + ".new");

		// se vuelve a leer lo guardado y se compara pixel a pixel
		var d3 = Dat.Load(datPath); var s3 = Spr.Load(sprPath);
		var t3 = d3.Creatures[lookType];
		for (int i = 0; i < ids.Count; i++)
		{
			var got = s3.Decode(d3.SpriteAt(t3.SpritePositions[i]));
			for (int k = 0; k < got.Length; k++)
				if (got[k] != wanted[i][k]) throw new Exception("El sprite " + i + " no se ha guardado igual");
		}
		return log + ". Guardado y releido igual. Copias: *.bak-" + stamp;
	}

	// posicion del byte "numero de grupos": justo antes del primer grupo, tras el 0xFF de los atributos
	static int FindGroups(Dat dat, DatThing thing)
	{
		var d = dat.Data;
		int p = thing.Start;
		while (true)
		{
			byte a = d[p++];
			if (a == 0xFF) return p;
			switch (a)
			{
				case 0: case 8: case 9: case 26: case 29: case 30: case 33: case 35: p += 2; break;
				case 22: case 25: p += 4; break;
				case 34: p += 6; p += 2 + (d[p] | (d[p + 1] << 8)); p += 4; break;
			}
		}
	}
}
