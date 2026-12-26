using System;
using System.Collections.Generic;
using System.IO;

// Cambia los dibujos de suelos, agua, bordes, plantas, entrenadores y bicis (dibujos.bin) en Tibia.dat y Tibia.spr del cliente.
// Los dibujos nuevos se anaden al final del .spr; los antiguos se quedan, asi que para volver atras basta el .dat.
// Si ya estaban puestos, quita los de la vez anterior y pone los de ahora. Usa Things.cs de tools/pokeassets.
public static class DibujosMapa
{
	// pone (o cambia) la luz de un objeto; 22 es la propiedad de luz de Tibia.dat
	static byte[] ConLuz(byte[] b, int fuerza, int color)
	{
		var r = new List<byte>(b);
		int p = 0;
		while (r[p] != 0xFF)
		{
			int a = r[p], n = 1;
			switch (a)
			{
				case 0: case 8: case 9: case 26: case 29: case 30: case 33: case 35: n += 2; break;
				case 22: case 25: n += 4; break;
				case 34: n += 8 + (r[p + 7] | (r[p + 8] << 8)) + 4; break;
			}
			if (a == 22) r.RemoveRange(p, n); else p += n;
		}
		r.InsertRange(p, new byte[] { 22, (byte)fuerza, (byte)(fuerza >> 8), (byte)color, (byte)(color >> 8) });
		return r.ToArray();
	}

	public static string Poner(string datPath, string sprPath, string binPath, string estadoPath, string copiaPath, bool sinEntrenadores)
	{
		var dat = Dat.Load(datPath);
		var bin = File.ReadAllBytes(binPath);
		if (bin[0] != 'V' || bin[1] != 'I' || bin[2] != 'S' || bin[3] != '2') throw new Exception("dibujos.bin no es valido");
		int p = 4;
		int n = BitConverter.ToInt32(bin, p); p += 4;
		var pos = new int[n]; var len = new int[n]; long total = 0;
		for (int i = 0; i < n; i++) { len[i] = BitConverter.ToInt32(bin, p); pos[i] = p + 4; p += 4 + len[i]; total += len[i]; }

		var spr = File.ReadAllBytes(sprPath);
		int count = (int)BitConverter.ToUInt32(spr, 4), oldCount = count;
		int oldStart = 8 + count * 4, dataEnd = spr.Length;
		if (File.Exists(estadoPath))
		{
			// "sprites_antes puestos bytes": solo se retiran si siguen siendo los ultimos
			var e = File.ReadAllText(estadoPath).Trim().Split(' ');
			int antes = int.Parse(e[0]), puestos = int.Parse(e[1]);
			if (antes + puestos == count) { count = antes; dataEnd -= int.Parse(e[2]); }
		}
		else
		{
			uint top = 0;
			foreach (var t in dat.Items.Values) foreach (int q in t.SpritePositions) if (dat.SpriteAt(q) > top) top = dat.SpriteAt(q);
			if (top > count) throw new Exception("Tibia.dat y Tibia.spr no son pareja");
		}

		var nuevo = new Dictionary<int, byte[]>();
		int m = BitConverter.ToInt32(bin, p); p += 4;
		for (int k = 0; k < m; k++)
		{
			int id = BitConverter.ToUInt16(bin, p); p += 2;
			var b = new List<byte>();
			var t = dat.Items[id];
			int cab = t.SpritePositions[0] - 7 - (t.Width > 1 || t.Height > 1 ? 1 : 0) - (t.Phases > 1 ? 6 + t.Phases * 8 : 0);
			if (dat.Data[cab - 1] != 0xFF || dat.Data[cab] != t.Width || dat.Data[cab + 1] != t.Height) throw new Exception("objeto " + id + ": cabecera inesperada");
			for (int i = t.Start; i < cab; i++) b.Add(dat.Data[i]); // las propiedades no cambian
			int w = bin[p], h = bin[p + 1];
			if (w != t.Width || h != t.Height) throw new Exception("objeto " + id + ": tamano distinto");
			b.Add(bin[p]); b.Add(bin[p + 1]);
			if (w > 1 || h > 1) b.Add(bin[p + 2]);
			for (int i = 3; i < 8; i++) b.Add(bin[p + i]);
			p += 8;
			int a = BitConverter.ToUInt16(bin, p); p += 2;
			for (int i = 0; i < a; i++) b.Add(bin[p++]);
			int q = BitConverter.ToInt32(bin, p); p += 4;
			for (int i = 0; i < q; i++, p += 4)
			{
				uint v = BitConverter.ToUInt32(bin, p);
				b.AddRange(BitConverter.GetBytes(v == 0 ? 0u : (uint)(count + v)));
			}
			nuevo[id] = b.ToArray();
		}

		// entrenadores y bicis: trozos fijos y listas de dibujos
		var nuevoC = new Dictionary<int, byte[]>();
		int mc = BitConverter.ToInt32(bin, p); p += 4;
		for (int k = 0; k < mc; k++)
		{
			int id = BitConverter.ToUInt16(bin, p), partes = BitConverter.ToUInt16(bin, p + 2); p += 4;
			var b = new List<byte>();
			for (int i = 0; i < partes; i++)
			{
				int tipo = bin[p], largo = BitConverter.ToInt32(bin, p + 1); p += 5;
				if (tipo == 0) { for (int j = 0; j < largo; j++) b.Add(bin[p++]); continue; }
				for (int j = 0; j < largo; j++, p += 4)
				{
					uint v = BitConverter.ToUInt32(bin, p);
					b.AddRange(BitConverter.GetBytes(v == 0 ? 0u : (uint)(count + v)));
				}
			}
			if (!dat.Creatures.ContainsKey(id)) throw new Exception("no existe el traje " + id);
			if (!sinEntrenadores) nuevoC[id] = b.ToArray();
		}
		if (p != bin.Length) throw new Exception("dibujos.bin no es valido");

		// objetos que cambiamos la vez anterior y ahora no: vuelven a su dibujo de antes
		if (File.Exists(estadoPath) && File.Exists(copiaPath))
		{
			var orig = Dat.Load(copiaPath);
			foreach (var kv in dat.Items)
			{
				if (nuevo.ContainsKey(kv.Key) || !orig.Items.ContainsKey(kv.Key)) continue;
				bool suelto = false;
				foreach (int q in kv.Value.SpritePositions) if (dat.SpriteAt(q) > count) { suelto = true; break; }
				if (!suelto) continue;
				var o = orig.Items[kv.Key]; var b = new byte[o.End - o.Start];
				Array.Copy(orig.Data, o.Start, b, 0, b.Length); nuevo[kv.Key] = b;
			}
			foreach (var kv in dat.Creatures)
			{
				if (nuevoC.ContainsKey(kv.Key) || !orig.Creatures.ContainsKey(kv.Key)) continue;
				bool suelto = false;
				foreach (int q in kv.Value.SpritePositions) if (dat.SpriteAt(q) > count) { suelto = true; break; }
				if (!suelto) continue;
				var o = orig.Creatures[kv.Key]; var b = new byte[o.End - o.Start];
				Array.Copy(orig.Data, o.Start, b, 0, b.Length); nuevoC[kv.Key] = b;
			}
		}

		// luces.txt (junto a dibujos.bin): "objeto intensidad color" -> esos objetos dan luz de noche
		int luces = 0;
		string lucesPath = Path.Combine(Path.GetDirectoryName(binPath), "luces.txt");
		if (File.Exists(lucesPath)) foreach (var linea in File.ReadAllLines(lucesPath))
		{
			var q = linea.Trim().Split(' ');
			if (q.Length < 3 || q[0].StartsWith("#")) continue;
			int id = int.Parse(q[0]), fuerza = int.Parse(q[1]), color = int.Parse(q[2]);
			byte[] b;
			if (!nuevo.TryGetValue(id, out b))
			{
				var t = dat.Items[id]; b = new byte[t.End - t.Start];
				Array.Copy(dat.Data, t.Start, b, 0, b.Length);
			}
			nuevo[id] = ConLuz(b, fuerza, color); luces++;
		}

		// si el cliente los tiene abiertos, para aqui
		using (new FileStream(datPath, FileMode.Open, FileAccess.ReadWrite, FileShare.None))
		using (new FileStream(sprPath, FileMode.Open, FileAccess.ReadWrite, FileShare.None)) { }

		using (var fs = new FileStream(datPath + ".new", FileMode.Create))
		{
			fs.Write(dat.Data, 0, 12);
			for (int id = 100; id <= dat.ItemCount; id++)
			{
				byte[] b;
				if (nuevo.TryGetValue(id, out b)) fs.Write(b, 0, b.Length);
				else fs.Write(dat.Data, dat.Items[id].Start, dat.Items[id].End - dat.Items[id].Start);
			}
			int fin = dat.ItemsEnd;
			for (int id = 1; id <= dat.CreatureCount; id++)
			{
				byte[] b; var t = dat.Creatures[id]; fin = t.End;
				if (nuevoC.TryGetValue(id, out b)) fs.Write(b, 0, b.Length);
				else fs.Write(dat.Data, t.Start, t.End - t.Start);
			}
			fs.Write(dat.Data, fin, dat.Data.Length - fin);
		}
		int nuevoStart = 8 + (count + n) * 4;
		long delta = (long)nuevoStart - oldStart;
		using (var fs = new FileStream(sprPath + ".new", FileMode.Create))
		using (var bw = new BinaryWriter(fs))
		{
			bw.Write(BitConverter.ToUInt32(spr, 0));
			bw.Write((uint)(count + n));
			for (int i = 0; i < count; i++)
			{
				uint o = BitConverter.ToUInt32(spr, 8 + i * 4);
				bw.Write(o == 0 ? 0u : (uint)(o + delta));
			}
			long at = nuevoStart + (long)(dataEnd - oldStart);
			for (int i = 0; i < n; i++) { bw.Write((uint)at); at += len[i]; }
			bw.Write(spr, oldStart, dataEnd - oldStart);
			for (int i = 0; i < n; i++) bw.Write(bin, pos[i], len[i]);
		}

		// comprobaciones antes de tocar los originales
		var d2 = Dat.Load(datPath + ".new");
		if (d2.ItemCount != dat.ItemCount || d2.CreatureCount != dat.CreatureCount || d2.EffectCount != dat.EffectCount || d2.MissileCount != dat.MissileCount) throw new Exception("Tibia.dat no se ha guardado bien");
		foreach (var tt in new[] { d2.Items, d2.Creatures }) foreach (var t in tt.Values) foreach (int q in t.SpritePositions) if (d2.SpriteAt(q) > count + n) throw new Exception("Tibia.dat pide un dibujo que no existe");
		var viejo = new Spr { Data = spr, Count = oldCount };
		var s2 = Spr.Load(sprPath + ".new");
		if (s2.Count != count + n) throw new Exception("Tibia.spr no se ha guardado bien");
		for (int i = 1; i <= n; i++) s2.Decode((uint)(count + i));
		for (int i = 1; i <= count; i += 4999)
		{
			var x = viejo.Decode((uint)i); var y = s2.Decode((uint)i);
			for (int j = 0; j < x.Length; j++) if (x[j] != y[j]) throw new Exception("El dibujo " + i + " ha cambiado");
		}
		if (!File.Exists(copiaPath)) File.Copy(datPath, copiaPath);
		File.WriteAllText(estadoPath, count + " " + n + " " + total);
		File.Copy(sprPath + ".new", sprPath, true); File.Delete(sprPath + ".new");
		File.Copy(datPath + ".new", datPath, true); File.Delete(datPath + ".new");
		return m + " objetos y " + (sinEntrenadores ? 0 : mc) + " trajes con dibujo nuevo, " + luces + " luces, " + n + " dibujos (" + (total / 1048576) + " MB).";
	}
}
