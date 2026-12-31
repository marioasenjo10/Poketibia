using System;
using System.Collections.Generic;
using System.IO;

// Cambia los dibujos de suelos, agua, bordes, plantas, entrenadores y bicis (dibujos.bin) en Tibia.dat y Tibia.spr del cliente.
// Los dibujos nuevos van al final del .spr. Los del cliente original se guardan enteros en Tibia.spr.base; Tibia.spr solo lleva los que se usan.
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

	// objeto de sombra: sin mas propiedades que "abajo" (2) y "no se mueve" (13); a juego con items.otb del servidor
	static byte[] SoloSombra(byte[] r)
	{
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
			p += n;
		}
		var b = new List<byte> { 2, 13 };
		for (; p < r.Length; p++) b.Add(r[p]);
		return b.ToArray();
	}

	static int FinAtributos(byte[] b)
	{
		int p = 0;
		while (b[p] != 0xFF)
		{
			int a = b[p], n = 1;
			switch (a)
			{
				case 0: case 8: case 9: case 26: case 29: case 30: case 33: case 35: n += 2; break;
				case 22: case 25: n += 4; break;
				case 34: n += 8 + (b[p + 7] | (b[p + 8] << 8)) + 4; break;
			}
			p += n;
		}
		return p;
	}

	// Sombra suave a los pies de cada criatura (Pokemon y personajes que no traen la suya). Se mete en su dibujo, por debajo.
	// Quieta y andando usa la misma, para que no tiemble. Devuelve null si no hace falta.
	static byte[] SombraCriatura(byte[] b, Spr spr, int baseCount, List<byte[]> extra, int firstId)
	{
		int p = 0;
		while (b[p] != 0xFF)
		{
			int a = b[p], n = 1;
			switch (a)
			{
				case 0: case 8: case 9: case 26: case 29: case 30: case 33: case 35: n += 2; break;
				case 22: case 25: n += 4; break;
				case 34: n += 8 + (b[p + 7] | (b[p + 8] << 8)) + 4; break;
			}
			p += n;
		}
		p++;
		int grupos = b[p++];
		var r = (byte[])b.Clone();
		double[][] el = null; int elW = 0, elH = 0; bool cambia = false;
		for (int g = 0; g < grupos; g++)
		{
			p++;
			int w = b[p], h = b[p + 1]; p += 2;
			if (w > 1 || h > 1) { if (b[p] == 67) return null; p++; }
			int l = b[p], x = b[p + 1], y = b[p + 2], z = b[p + 3], f = b[p + 4]; p += 5;
			if (f > 1) p += 6 + f * 8;
			int W = w * 32, H = h * 32, porFase = w * h * l * x * y * z, at = p;
			p += porFase * f * 4;
			if (el == null || elW != W || elH != H || el.Length != x)
			{
				el = new double[x][]; elW = W; elH = H;
				for (int d = 0; d < x; d++)
				{
					// silueta de la primera fase; si esta vacia, de la siguiente
					for (int fase = 0; fase < f && el[d] == null; fase++)
					{
						var al = new bool[W * H]; int total = 0;
						for (int j = 0; j < h; j++) for (int i = 0; i < w; i++)
						{
							uint id = BitConverter.ToUInt32(b, at + 4 * (fase * porFase + d * l * h * w + j * w + i));
							if (id == 0) continue;
							var px = spr.Decode(id); int x0 = (w - 1 - i) * 32, y0 = (h - 1 - j) * 32;
							for (int k = 0; k < 1024; k++)
							{
								int A = px[k * 4 + 3];
								if (A > 0 && A < 255 && px[k * 4] == 21 && px[k * 4 + 1] == 27 && px[k * 4 + 2] == 45) return null; // ya la tiene
								if (A > 150) { al[(y0 + k / 32) * W + x0 + k % 32] = true; total++; }
							}
						}
						if (total < 50) continue;
						int arriba = H, abajo = 0;
						for (int k = 0; k < al.Length; k++) if (al[k]) { arriba = Math.Min(arriba, k / W); abajo = Math.Max(abajo, k / W); }
						int corte = abajo - (int)((abajo - arriba + 1) * .45), iz = W, de = 0;
						var col = new int[W]; int suma = 0, va = 0;
						for (int yy = corte; yy <= abajo; yy++) for (int xx = 0; xx < W; xx++) if (al[yy * W + xx]) { col[xx]++; suma++; }
						for (int xx = 0; xx < W; xx++) { va += col[xx]; if (iz == W && va > suma * .04) iz = xx; if (va <= suma * .96) de = xx + 1; }
						de = Math.Min(W - 1, Math.Max(de, iz));
						double an = de - iz + 1, rx = Math.Max(10, an * .62 + 2.5), ry = Math.Max(4.6, Math.Min(rx * .40, 13));
						double cx = (iz + de + 1) / 2.0 + an * .07 + 1.5, cy = abajo + 1 - ry * .25;
						if (cx + rx > W - .5) { double q = Math.Min(cx + rx - (W - .5), an * .12 + 2); cx -= q; if (cx + rx > W - .5) rx = W - .5 - cx; }
						if (cx - rx < .5) rx = cx - .5;
						if (cy + ry > H - .5) cy = H - .5 - ry;
						el[d] = new[] { cx, cy, rx, ry };
					}
				}
			}
			for (int fase = 0; fase < f; fase++) for (int c = 0; c < z; c++) for (int d = 0; d < x; d++)
			{
				var e = el[d]; if (e == null || e[2] < 4) continue;
				bool hay = false; int ini = fase * porFase + ((c * y) * x + d) * l * h * w;
				for (int q = 0; q < w * h; q++) if (BitConverter.ToUInt32(b, at + 4 * (ini + q)) != 0) hay = true;
				if (!hay) continue;
				for (int j = 0; j < h; j++) for (int i = 0; i < w; i++)
				{
					int x0 = (w - 1 - i) * 32, y0 = (h - 1 - j) * 32;
					if (e[0] + e[2] < x0 || e[0] - e[2] > x0 + 32 || e[1] + e[3] < y0 || e[1] - e[3] > y0 + 32) continue;
					int en = at + 4 * (ini + j * w + i); uint id = BitConverter.ToUInt32(b, en);
					var px = id == 0 ? new byte[4096] : spr.Decode(id); bool toca = false;
					for (int k = 0; k < 1024; k++)
					{
						int A = px[k * 4 + 3]; if (A == 255) continue;
						double ux = (x0 + k % 32 + .5 - e[0]) / e[2], uy = (y0 + k / 32 + .5 - e[1]) / e[3], m = Math.Sqrt(ux * ux + uy * uy);
						double s = .52 * Math.Max(0, Math.Min(1, (1 - m) * Math.Min(e[2], e[3]) / 1.8)); if (s < .02) continue;
						double a = A / 255.0, t = a + s * (1 - a); toca = true;
						px[k * 4] = (byte)Math.Round((px[k * 4] * a + 21 * s * (1 - a)) / t);
						px[k * 4 + 1] = (byte)Math.Round((px[k * 4 + 1] * a + 27 * s * (1 - a)) / t);
						px[k * 4 + 2] = (byte)Math.Round((px[k * 4 + 2] * a + 45 * s * (1 - a)) / t);
						px[k * 4 + 3] = (byte)Math.Round(t * 255);
					}
					if (!toca) continue;
					extra.Add(Spr.Encode(px)); cambia = true;
					Array.Copy(BitConverter.GetBytes((uint)(firstId + extra.Count - 1)), 0, r, en, 4);
				}
			}
		}
		return cambia ? r : null;
	}

	// pasa por una lista de efectos o proyectiles sumando "suma" a los numeros de dibujo; devuelve donde acaba
	static int Saltar(byte[] d, int p, int suma)
	{
		int n = BitConverter.ToInt32(d, p); p += 4;
		for (int k = 0; k < n; k++)
		{
			p += 10; p += 2 + BitConverter.ToUInt16(d, p);
			int q = BitConverter.ToInt32(d, p); p += 4;
			for (int i = 0; i < q; i++, p += 4)
			{
				uint v = BitConverter.ToUInt32(d, p);
				if (suma > 0 && v != 0) Array.Copy(BitConverter.GetBytes((uint)(v + suma)), 0, d, p, 4);
			}
		}
		return p;
	}

	// mejoras.bin (suelos a doble detalle, fachadas): se anade a dibujos.bin. Lo que repite un objeto sustituye al dibujo anterior.
	// Va aparte para poder rehacer dibujos.bin sin perderlo.
	public static void Unir(string binPath, string mejorasPath)
	{
		var a = File.ReadAllBytes(binPath); var b = File.ReadAllBytes(mejorasPath);
		if (a[0] != 'V' || a[1] != 'I' || a[2] != 'S' || a[3] != '2') throw new Exception("dibujos.bin no es valido");
		if (b[0] != 'M' || b[1] != 'E' || b[2] != 'J' || b[3] != '1') throw new Exception("mejoras.bin no es valido");
		int na = BitConverter.ToInt32(a, 4), nb = BitConverter.ToInt32(b, 4), pa = 8, pb = 8;
		for (int i = 0; i < na; i++) pa += 4 + BitConverter.ToInt32(a, pa);
		for (int i = 0; i < nb; i++) pb += 4 + BitConverter.ToInt32(b, pb);
		int ma = BitConverter.ToInt32(a, pa), mb = BitConverter.ToInt32(b, pb), fa = pa + 4, fb = pb + 4;
		for (int k = 0; k < ma; k++) { fa += 10; fa += 2 + BitConverter.ToUInt16(a, fa); fa += 4 + 4 * BitConverter.ToInt32(a, fa); }
		for (int k = 0; k < mb; k++)
		{
			fb += 10; fb += 2 + BitConverter.ToUInt16(b, fb);
			int q = BitConverter.ToInt32(b, fb); fb += 4;
			for (int i = 0; i < q; i++, fb += 4)
			{
				uint v = BitConverter.ToUInt32(b, fb);
				if (v != 0) Array.Copy(BitConverter.GetBytes((uint)(v + na)), 0, b, fb, 4);
			}
		}
		// detras de los objetos puede traer efectos y proyectiles (bolas.bin): van detras de los de dibujos.bin
		int ea = -1, pr = -1, na1 = 0, na2 = 0, eb = -1, prb = -1, nb1 = 0, nb2 = 0;
		if (fb != b.Length)
		{
			int fc = fa, mc = BitConverter.ToInt32(a, fc); fc += 4;
			for (int k = 0; k < mc; k++)
			{
				int partes = BitConverter.ToUInt16(a, fc + 2); fc += 4;
				for (int i = 0; i < partes; i++) { int tipo = a[fc], largo = BitConverter.ToInt32(a, fc + 1); fc += 5 + (tipo == 0 ? largo : 4 * largo); }
			}
			ea = fc; na1 = BitConverter.ToInt32(a, fc); fc = Saltar(a, fc, 0); pr = fc; na2 = BitConverter.ToInt32(a, fc); fc = Saltar(a, fc, 0);
			eb = fb; nb1 = BitConverter.ToInt32(b, fb); fb = Saltar(b, fb, na); prb = fb; nb2 = BitConverter.ToInt32(b, fb); fb = Saltar(b, fb, na);
			if (fc != a.Length) throw new Exception("dibujos.bin no es valido");
		}
		if (fb != b.Length) throw new Exception("mejoras.bin no es valido");
		int finB = eb < 0 ? b.Length : eb;
		using (var fs = new FileStream(binPath, FileMode.Create))
		{
			fs.Write(a, 0, 4); fs.Write(BitConverter.GetBytes(na + nb), 0, 4);
			fs.Write(a, 8, pa - 8); fs.Write(b, 8, pb - 8);
			fs.Write(BitConverter.GetBytes(ma + mb), 0, 4);
			fs.Write(a, pa + 4, fa - pa - 4); fs.Write(b, pb + 4, finB - pb - 4);
			if (eb < 0) { fs.Write(a, fa, a.Length - fa); return; }
			fs.Write(a, fa, ea - fa);
			fs.Write(BitConverter.GetBytes(na1 + nb1), 0, 4); fs.Write(a, ea + 4, pr - ea - 4); fs.Write(b, eb + 4, prb - eb - 4);
			fs.Write(BitConverter.GetBytes(na2 + nb2), 0, 4); fs.Write(a, pr + 4, a.Length - pr - 4); fs.Write(b, prb + 4, b.Length - prb - 4);
		}
	}

	// trajes.bin (personajes hechos despues, p. ej. el Alto Mando): se anade a dibujos.bin. Si repite un traje, vale el nuevo.
	public static void UnirTrajes(string binPath, string trajesPath)
	{
		var a = File.ReadAllBytes(binPath); var b = File.ReadAllBytes(trajesPath);
		if (a[0] != 'V' || a[1] != 'I' || a[2] != 'S' || a[3] != '2') throw new Exception("dibujos.bin no es valido");
		if (b[0] != 'T' || b[1] != 'R' || b[2] != 'A' || b[3] != '1') throw new Exception("trajes.bin no es valido");
		int na = BitConverter.ToInt32(a, 4), nb = BitConverter.ToInt32(b, 4), pa = 8, pb = 8;
		for (int i = 0; i < na; i++) pa += 4 + BitConverter.ToInt32(a, pa);
		for (int i = 0; i < nb; i++) pb += 4 + BitConverter.ToInt32(b, pb);
		int fa = Saltar(a, pa, 0), ma = BitConverter.ToInt32(a, fa), mb = BitConverter.ToInt32(b, pb); // detras de los objetos van los trajes
		int ta = SaltarTrajes(a, fa, 0);
		if (SaltarTrajes(b, pb, na) != b.Length) throw new Exception("trajes.bin no es valido");
		using (var fs = new FileStream(binPath, FileMode.Create))
		{
			fs.Write(a, 0, 4); fs.Write(BitConverter.GetBytes(na + nb), 0, 4);
			fs.Write(a, 8, pa - 8); fs.Write(b, 8, pb - 8);
			fs.Write(a, pa, fa - pa);
			fs.Write(BitConverter.GetBytes(ma + mb), 0, 4);
			fs.Write(a, fa + 4, ta - fa - 4); fs.Write(b, pb + 4, b.Length - pb - 4);
			fs.Write(a, ta, a.Length - ta);
		}
	}

	// pasa por la lista de trajes sumando "suma" a los numeros de dibujo; devuelve donde acaba
	static int SaltarTrajes(byte[] d, int p, int suma)
	{
		int n = BitConverter.ToInt32(d, p); p += 4;
		for (int k = 0; k < n; k++)
		{
			int partes = BitConverter.ToUInt16(d, p + 2); p += 4;
			for (int i = 0; i < partes; i++)
			{
				int tipo = d[p], largo = BitConverter.ToInt32(d, p + 1); p += 5;
				if (tipo == 0) { p += largo; continue; }
				for (int j = 0; j < largo; j++, p += 4)
				{
					uint v = BitConverter.ToUInt32(d, p);
					if (suma > 0 && v != 0) Array.Copy(BitConverter.GetBytes((uint)(v + suma)), 0, d, p, 4);
				}
			}
		}
		return p;
	}

	// Tibia.spr.base: los dibujos que traia el cliente, enteros. Tibia.spr es la version ligera (sin lo que nada usa),
	// asi que siempre se parte de la base. Se saca una vez del Tibia.spr completo y se rehace si se instalo con "completo".
	public static void PrepararBase(string sprPath, string estadoPath, string basePath)
	{
		var spr = File.ReadAllBytes(sprPath);
		int count = (int)BitConverter.ToUInt32(spr, 4), antes = -1, puestos = 0, bytes = 0; bool ligero = false;
		if (File.Exists(estadoPath))
		{
			var e = File.ReadAllText(estadoPath).Trim().Split(' ');
			antes = int.Parse(e[0]); puestos = int.Parse(e[1]); bytes = int.Parse(e[2]); ligero = e.Length > 3 && e[3] == "ligero";
		}
		if (ligero)
		{
			if (!File.Exists(basePath)) throw new Exception("Tibia.spr es la version ligera y falta Tibia.spr.base: sin ella no se pueden rehacer los dibujos");
			if (count != antes + puestos && count != antes) throw new Exception("Otra herramienta ha anadido dibujos a la version ligera de Tibia.spr. Ejecuta antes poner-dibujos-completo.bat, y despues esa herramienta");
			return;
		}
		int vacios = 0;
		for (int i = 0; i < count; i++) if (BitConverter.ToUInt32(spr, 8 + i * 4) == 0) vacios++;
		if (antes < 0 && vacios > count / 4) throw new Exception("Tibia.spr es la version ligera y falta Tibia.spr.base: sin ella no se pueden rehacer los dibujos");
		int n = count, fin = spr.Length, inicio = 8 + count * 4;
		if (antes >= 0 && antes + puestos == count) { n = antes; fin -= bytes; }
		uint delta = (uint)((count - n) * 4);
		using (var fs = new FileStream(basePath + ".new", FileMode.Create))
		using (var bw = new BinaryWriter(fs))
		{
			bw.Write(BitConverter.ToUInt32(spr, 0)); bw.Write((uint)n);
			for (int i = 0; i < n; i++) { uint o = BitConverter.ToUInt32(spr, 8 + i * 4); bw.Write(o == 0 ? 0u : o - delta); }
			bw.Write(spr, inicio, fin - inicio);
		}
		var a = new Spr { Data = spr, Count = count }; var b = Spr.Load(basePath + ".new");
		for (int i = 1; i <= n; i += 7)
		{
			var x = a.Decode((uint)i); var y = b.Decode((uint)i);
			for (int j = 0; j < x.Length; j++) if (x[j] != y[j]) throw new Exception("Tibia.spr.base no se ha guardado bien");
		}
		File.Copy(basePath + ".new", basePath, true); File.Delete(basePath + ".new");
	}

	// Quita del .spr el contenido de los dibujos que no usa ningun objeto, traje, efecto ni proyectil, y guarda una sola vez los repetidos.
	// Los numeros no cambian: los que sobran se quedan vacios.
	static string Aligerar(Dat dat, Spr s, string salida)
	{
		var usa = new bool[s.Count + 1];
		foreach (var tt in new[] { dat.Items, dat.Creatures, dat.Effects, dat.Missiles }) foreach (var t in tt.Values) foreach (int q in t.SpritePositions) usa[dat.SpriteAt(q)] = true;
		usa[0] = false;
		var donde = new uint[s.Count + 1]; var vistos = new Dictionary<string, uint>(); int quedan = 0;
		using (var md5 = System.Security.Cryptography.MD5.Create())
		using (var fs = new FileStream(salida, FileMode.Create))
		{
			long at = 8 + (long)s.Count * 4; fs.Position = at;
			for (int i = 1; i <= s.Count; i++)
			{
				if (!usa[i]) continue;
				int o = (int)BitConverter.ToUInt32(s.Data, 8 + (i - 1) * 4);
				if (o == 0) continue;
				int largo = 5 + (s.Data[o + 3] | (s.Data[o + 4] << 8)); quedan++;
				string h = Convert.ToBase64String(md5.ComputeHash(s.Data, o, largo)); uint ya;
				if (vistos.TryGetValue(h, out ya)) { donde[i] = ya; continue; }
				donde[i] = (uint)at; vistos[h] = (uint)at; fs.Write(s.Data, o, largo); at += largo;
			}
			fs.Position = 0; fs.Write(s.Data, 0, 8);
			for (int i = 1; i <= s.Count; i++) fs.Write(BitConverter.GetBytes(donde[i]), 0, 4);
		}
		// se comprueban todos los que se usan, byte a byte
		var r = Spr.Load(salida);
		if (r.Count != s.Count) throw new Exception("la version ligera no se ha guardado bien");
		for (int i = 1; i <= s.Count; i++)
		{
			if (!usa[i]) continue;
			int a = (int)BitConverter.ToUInt32(s.Data, 8 + (i - 1) * 4), b = (int)BitConverter.ToUInt32(r.Data, 8 + (i - 1) * 4);
			if (a == 0 && b == 0) continue;
			if (a == 0 || b == 0) throw new Exception("la version ligera ha perdido el dibujo " + i);
			int largo = 5 + (s.Data[a + 3] | (s.Data[a + 4] << 8));
			for (int j = 0; j < largo; j++) if (s.Data[a + j] != r.Data[b + j]) throw new Exception("la version ligera ha cambiado el dibujo " + i);
		}
		return " Tibia.spr ligero: " + (r.Data.Length / 1048576) + " MB (completo, " + (s.Data.Length / 1048576) + "), " + quedan + " dibujos en uso de " + s.Count + ".";
	}

	public static string Poner(string datPath, string sprPath, string binPath, string estadoPath, string copiaPath, bool sinEntrenadores, string basePath, bool completo)
	{
		var dat = Dat.Load(datPath);
		var bin = File.ReadAllBytes(binPath);
		if (bin[0] != 'V' || bin[1] != 'I' || bin[2] != 'S' || bin[3] != '2') throw new Exception("dibujos.bin no es valido");
		int p = 4;
		int n = BitConverter.ToInt32(bin, p); p += 4;
		var pos = new int[n]; var len = new int[n]; long total = 0;
		for (int i = 0; i < n; i++) { len[i] = BitConverter.ToInt32(bin, p); pos[i] = p + 4; p += 4 + len[i]; total += len[i]; }

		var spr = File.ReadAllBytes(basePath);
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
						if (!sinEntrenadores) nuevoC[id] = b.ToArray();
		}
		// efectos de los ataques: mismo formato que los objetos
		var nuevoE = new Dictionary<int, byte[]>(); var nuevoM = new Dictionary<int, byte[]>(); int me = 0, mm = 0;
		for (int tanda = 0; tanda < 2 && p < bin.Length; tanda++)
		{
			var origen = tanda == 0 ? dat.Effects : dat.Missiles; var destino = tanda == 0 ? nuevoE : nuevoM;
			int cuantos = BitConverter.ToInt32(bin, p); p += 4; if (tanda == 0) me = cuantos; else mm = cuantos;
			for (int k = 0; k < cuantos; k++)
			{
				int id = BitConverter.ToUInt16(bin, p); p += 2; var t = origen[id]; var b = new List<byte>();
				int cab = t.SpritePositions[0] - 7 - (t.Width > 1 || t.Height > 1 ? 1 : 0) - (t.Phases > 1 ? 6 + t.Phases * 8 : 0);
				if (dat.Data[cab - 1] != 0xFF || dat.Data[cab] != t.Width || dat.Data[cab + 1] != t.Height) throw new Exception("efecto " + id + ": cabecera inesperada");
				for (int i = t.Start; i < cab; i++) b.Add(dat.Data[i]);
				for (int i = 0; i < 8; i++) b.Add(bin[p + i]);
				p += 8; int a = BitConverter.ToUInt16(bin, p); p += 2;
				for (int i = 0; i < a; i++) b.Add(bin[p++]);
				int q = BitConverter.ToInt32(bin, p); p += 4;
				for (int i = 0; i < q; i++, p += 4) { uint v = BitConverter.ToUInt32(bin, p); b.AddRange(BitConverter.GetBytes(v == 0 ? 0u : (uint)(count + v))); }
				destino[id] = b.ToArray();
			}
		}
		if (p != bin.Length) throw new Exception("dibujos.bin no es valido");
		var propios = new HashSet<int>(nuevoC.Keys);
		// trajes que tenia el cliente al principio; los jinetes nuevos van detras, seguidos
		int trajesBase = File.Exists(copiaPath) ? Dat.Load(copiaPath).CreatureCount : dat.CreatureCount, trajes = trajesBase;
		foreach (int id in propios) if (id > trajes) trajes = id;
		for (int id = trajesBase + 1; id <= trajes; id++) if (!nuevoC.ContainsKey(id)) throw new Exception("falta el traje " + id);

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

		if (File.Exists(estadoPath) && File.Exists(copiaPath))
		{
			var orig = Dat.Load(copiaPath);
			foreach (var par in new[] { new { A = dat.Effects, O = orig.Effects, N = nuevoE }, new { A = dat.Missiles, O = orig.Missiles, N = nuevoM } })
			foreach (var kv in par.A)
			{
				if (par.N.ContainsKey(kv.Key) || !par.O.ContainsKey(kv.Key)) continue;
				bool suelto = false;
				foreach (int q in kv.Value.SpritePositions) if (dat.SpriteAt(q) > count) { suelto = true; break; }
				if (!suelto) continue;
				var o = par.O[kv.Key]; var b = new byte[o.End - o.Start];
				Array.Copy(orig.Data, o.Start, b, 0, b.Length); par.N[kv.Key] = b;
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

		// sombra.txt (junto a dibujos.bin): objetos libres que hacen de sombra
		string sombraPath = Path.Combine(Path.GetDirectoryName(binPath), "sombra.txt");
		if (File.Exists(sombraPath)) foreach (var s in File.ReadAllText(sombraPath).Trim().Split(' '))
		{
			int id = int.Parse(s);
			if (!nuevo.ContainsKey(id)) throw new Exception("sombra " + id + ": sin dibujo");
			nuevo[id] = SoloSombra(nuevo[id]);
		}

		// sombra de Pokemon y personajes
		var extra = new List<byte[]>(); int conSombra = 0, cadaveres = 0;
		if (!sinEntrenadores)
		{
			var lee = new Spr { Data = spr, Count = oldCount };
			foreach (var kv in dat.Creatures)
			{
				if (propios.Contains(kv.Key) || kv.Key > trajesBase) continue;
				byte[] b;
				if (!nuevoC.TryGetValue(kv.Key, out b))
				{
					b = new byte[kv.Value.End - kv.Value.Start];
					Array.Copy(dat.Data, kv.Value.Start, b, 0, b.Length);
				}
				int antes = extra.Count;
				try { var r = SombraCriatura(b, lee, count, extra, count + n + 1); if (r != null) { nuevoC[kv.Key] = r; conSombra++; } }
				catch (Exception) { extra.RemoveRange(antes, extra.Count - antes); }
			}
			// los cadaveres tambien (cadaveres.txt): mismo calculo, haciendolos pasar por un traje de una sola postura
			string cadPath = Path.Combine(Path.GetDirectoryName(binPath), "cadaveres.txt");
			if (File.Exists(cadPath)) foreach (var s in File.ReadAllText(cadPath).Trim().Split(' '))
			{
				int id = int.Parse(s); byte[] b;
				if (!nuevo.TryGetValue(id, out b))
				{
					var t = dat.Items[id]; b = new byte[t.End - t.Start];
					Array.Copy(dat.Data, t.Start, b, 0, b.Length);
				}
				int antes = extra.Count;
				try
				{
					int ff = FinAtributos(b); var c = new byte[b.Length + 2];
					Array.Copy(b, 0, c, 0, ff + 1); c[ff + 1] = 1; Array.Copy(b, ff + 1, c, ff + 3, b.Length - ff - 1);
					var r = SombraCriatura(c, lee, count, extra, count + n + 1);
					if (r != null) { var q = new byte[b.Length]; Array.Copy(r, 0, q, 0, ff + 1); Array.Copy(r, ff + 3, q, ff + 1, b.Length - ff - 1); nuevo[id] = q; cadaveres++; }
				}
				catch (Exception) { extra.RemoveRange(antes, extra.Count - antes); }
			}
			foreach (var e in extra) total += e.Length;
		}
		int nTodos = n + extra.Count;

		// si el cliente los tiene abiertos, para aqui
		using (new FileStream(datPath, FileMode.Open, FileAccess.ReadWrite, FileShare.None))
		using (new FileStream(sprPath, FileMode.Open, FileAccess.ReadWrite, FileShare.None)) { }

		using (var fs = new FileStream(datPath + ".new", FileMode.Create))
		{
			fs.Write(dat.Data, 0, 6); fs.Write(BitConverter.GetBytes((ushort)trajes), 0, 2); fs.Write(dat.Data, 8, 4);
			for (int id = 100; id <= dat.ItemCount; id++)
			{
				byte[] b;
				if (nuevo.TryGetValue(id, out b)) fs.Write(b, 0, b.Length);
				else fs.Write(dat.Data, dat.Items[id].Start, dat.Items[id].End - dat.Items[id].Start);
			}
			int fin = dat.ItemsEnd;
			foreach (var t in dat.Creatures.Values) if (t.End > fin) fin = t.End;
			for (int id = 1; id <= trajes; id++)
			{
				byte[] b;
				if (nuevoC.TryGetValue(id, out b)) fs.Write(b, 0, b.Length);
				else { var t = dat.Creatures[id]; fs.Write(dat.Data, t.Start, t.End - t.Start); }
			}
			for (int id = 1; id <= dat.EffectCount; id++)
			{
				byte[] b; var t = dat.Effects[id]; fin = t.End;
				if (nuevoE.TryGetValue(id, out b)) fs.Write(b, 0, b.Length);
				else fs.Write(dat.Data, t.Start, t.End - t.Start);
			}
			for (int id = 1; id <= dat.MissileCount; id++)
			{
				byte[] b; var t = dat.Missiles[id]; fin = t.End;
				if (nuevoM.TryGetValue(id, out b)) fs.Write(b, 0, b.Length);
				else fs.Write(dat.Data, t.Start, t.End - t.Start);
			}
			fs.Write(dat.Data, fin, dat.Data.Length - fin);
		}
		int nuevoStart = 8 + (count + nTodos) * 4;
		long delta = (long)nuevoStart - oldStart;
		using (var fs = new FileStream(sprPath + ".new", FileMode.Create))
		using (var bw = new BinaryWriter(fs))
		{
			bw.Write(BitConverter.ToUInt32(spr, 0));
			bw.Write((uint)(count + nTodos));
			for (int i = 0; i < count; i++)
			{
				uint o = BitConverter.ToUInt32(spr, 8 + i * 4);
				bw.Write(o == 0 ? 0u : (uint)(o + delta));
			}
			long at = nuevoStart + (long)(dataEnd - oldStart);
			for (int i = 0; i < n; i++) { bw.Write((uint)at); at += len[i]; }
			foreach (var e in extra) { bw.Write((uint)at); at += e.Length; }
			bw.Write(spr, oldStart, dataEnd - oldStart);
			for (int i = 0; i < n; i++) bw.Write(bin, pos[i], len[i]);
			foreach (var e in extra) bw.Write(e, 0, e.Length);
		}

		// comprobaciones antes de tocar los originales
		var d2 = Dat.Load(datPath + ".new");
		// el cliente mete cada fase en una textura de 1024 trozos como mucho (con colores elegibles cuenta por 5); si no cabe, se cierra
		foreach (var kv in d2.Creatures) if (nuevoC.ContainsKey(kv.Key))
		{
			var by = d2.Data; int p1 = kv.Value.Start;
			while (by[p1] != 0xFF)
			{
				int a1 = by[p1], n1 = 1;
				switch (a1)
				{
					case 0: case 8: case 9: case 26: case 29: case 30: case 33: case 35: n1 += 2; break;
					case 22: case 25: n1 += 4; break;
					case 34: n1 += 8 + (by[p1 + 7] | (by[p1 + 8] << 8)) + 4; break;
				}
				p1 += n1;
			}
			p1++; int gr = by[p1++];
			for (int g1 = 0; g1 < gr; g1++)
			{
				p1++; int w1 = by[p1], h1 = by[p1 + 1]; p1 += 2; if (w1 > 1 || h1 > 1) p1++;
				int l1 = by[p1], pat = by[p1 + 1] * by[p1 + 2] * by[p1 + 3], f1 = by[p1 + 4]; p1 += 5; if (f1 > 1) p1 += 6 + f1 * 8;
				if (w1 * h1 * pat * (l1 > 1 ? 5 : 1) > 1024) throw new Exception("traje " + kv.Key + ": pasa de 1024 trozos por fase y el cliente se cerraria");
				p1 += w1 * h1 * l1 * pat * f1 * 4;
			}
		}
		if (d2.ItemCount != dat.ItemCount || d2.CreatureCount != trajes || d2.EffectCount != dat.EffectCount || d2.MissileCount != dat.MissileCount) throw new Exception("Tibia.dat no se ha guardado bien");
		foreach (var tt in new[] { d2.Items, d2.Creatures, d2.Effects, d2.Missiles }) foreach (var t in tt.Values) foreach (int q in t.SpritePositions) if (d2.SpriteAt(q) > count + nTodos) throw new Exception("Tibia.dat pide un dibujo que no existe");
		var viejo = new Spr { Data = spr, Count = oldCount };
		var s2 = Spr.Load(sprPath + ".new");
		if (s2.Count != count + nTodos) throw new Exception("Tibia.spr no se ha guardado bien");
		for (int i = 1; i <= nTodos; i++) s2.Decode((uint)(count + i));
		for (int i = 1; i <= count; i += 4999)
		{
			var x = viejo.Decode((uint)i); var y = s2.Decode((uint)i);
			for (int j = 0; j < x.Length; j++) if (x[j] != y[j]) throw new Exception("El dibujo " + i + " ha cambiado");
		}
		if (!File.Exists(copiaPath)) File.Copy(datPath, copiaPath);
		string peso = "";
		if (!completo)
		{
			viejo = null;
			peso = Aligerar(d2, s2, sprPath + ".ligero"); s2 = null;
			File.Delete(sprPath + ".new"); File.Move(sprPath + ".ligero", sprPath + ".new");
		}
		File.WriteAllText(estadoPath, count + " " + nTodos + " " + total + (completo ? "" : " ligero"));
		File.Copy(sprPath + ".new", sprPath, true); File.Delete(sprPath + ".new");
		File.Copy(datPath + ".new", datPath, true); File.Delete(datPath + ".new");
		return m + " objetos y " + (sinEntrenadores ? 0 : mc) + " trajes con dibujo nuevo, " + me + " efectos, " + mm + " proyectiles, " + luces + " luces, " + conSombra + " criaturas y " + cadaveres + " cadaveres con sombra, " + nTodos + " dibujos (" + (total / 1048576) + " MB)." + peso;
	}
}
