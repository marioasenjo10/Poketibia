using System;
using System.Collections.Generic;
using System.Drawing;
using System.IO;

// Cambia el dibujo de una criatura de 1x1 casillas (un Pokemon) por una tira PNG con todos sus dibujos
// de 32x32 en fila, en el orden de SpriteDump (fase > direccion: arriba, derecha, abajo, izquierda).
// No pisa sprites: anade los nuevos al final de Tibia.spr y apunta a ellos solo esa criatura.
//   Add-Type -Path Otb.cs,Things.cs,CreatureSwap.cs -ReferencedAssemblies System.Drawing
//   [CreatureSwap]::Run(dat, spr, lookType, tira.png, $true)   # $true = solo comprobar
public static class CreatureSwap
{
	public static string Run(string datPath, string sprPath, int lookType, string stripPath, bool dryRun)
	{
		var dat = Dat.Load(datPath); var spr = Spr.Load(sprPath);
		var thing = dat.Creatures[lookType];
		// algunas guardan la pose quieta y los pasos en dos grupos: SpritePositions los lleva seguidos
		int frames = thing.SpritePositions.Count;
		int first = thing.PatX * thing.PatY * thing.PatZ * thing.Phases;
		if (thing.Width != 1 || thing.Height != 1 || thing.Layers != 1 || thing.PatX != 4 || thing.PatY != 1 || thing.PatZ != 1
			|| frames < first || frames % 4 != 0)
			throw new Exception("Solo criaturas de 1x1, una capa y 4 direcciones");

		var added = new List<byte[]>();
		var wanted = new List<byte[]>();
		using (var strip = new Bitmap(stripPath))
		{
			if (strip.Width != frames * 32 || strip.Height != 32) throw new Exception("La tira debe medir " + frames * 32 + "x32");
			for (int n = 0; n < frames; n++)
			{
				var px = new byte[32 * 32 * 4];
				for (int y = 0; y < 32; y++)
					for (int x = 0; x < 32; x++)
					{
						var c = strip.GetPixel(n * 32 + x, y);
						if (c.A < 12) continue;
						int i = (y * 32 + x) * 4;
						px[i] = c.R; px[i + 1] = c.G; px[i + 2] = c.B; px[i + 3] = c.A;
					}
				wanted.Add(px);
				added.Add(Spr.Encode(px));
			}
		}

		var data = (byte[])dat.Data.Clone();
		for (int n = 0; n < frames; n++)
			Array.Copy(BitConverter.GetBytes((uint)(spr.Count + n + 1)), 0, data, thing.SpritePositions[n], 4);
		var log = "criatura " + lookType + ": " + frames + " dibujos, sprites " + (spr.Count + 1) + "-" + (spr.Count + frames);
		if (dryRun) return log + ". Prueba OK (no se ha modificado nada).";

		// si el cliente tiene los archivos abiertos no se toca ninguno (los dos tienen que ir a la vez)
		using (new FileStream(datPath, FileMode.Open, FileAccess.ReadWrite, FileShare.None))
		using (new FileStream(sprPath, FileMode.Open, FileAccess.ReadWrite, FileShare.None)) { }
		string stamp = DateTime.Now.ToString("yyyyMMdd-HHmmss");
		File.Copy(datPath, datPath + ".bak-" + stamp);
		File.Copy(sprPath, sprPath + ".bak-" + stamp);
		spr.Save(sprPath + ".new", added);
		File.WriteAllBytes(datPath + ".new", data);
		Dat.Load(datPath + ".new");
		Spr.Load(sprPath + ".new").Decode((uint)(spr.Count + frames));
		File.Copy(sprPath + ".new", sprPath, true); File.Delete(sprPath + ".new");
		File.Copy(datPath + ".new", datPath, true); File.Delete(datPath + ".new");

		// se vuelve a leer lo guardado y se compara pixel a pixel
		var d2 = Dat.Load(datPath); var s2 = Spr.Load(sprPath);
		var t2 = d2.Creatures[lookType];
		for (int n = 0; n < frames; n++)
		{
			var got = s2.Decode(d2.SpriteAt(t2.SpritePositions[n]));
			for (int i = 0; i < got.Length; i++)
				if (got[i] != wanted[n][i]) throw new Exception("El dibujo " + n + " no se ha guardado igual");
		}
		return log + ". Guardado y releido igual. Copias: *.bak-" + stamp;
	}
}
