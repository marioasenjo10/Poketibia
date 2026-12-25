using System;
using System.IO;
using System.Security.Cryptography;

// Aplica un parche al mapa (.otbm): trozos "posicion, cuanto quitar, que poner". Solo actua si el mapa es exactamente
// el que se uso para preparar el parche, y comprueba el resultado antes de sustituirlo. Deja copia .bak-<fecha>.
public static class ParcheMapa
{
	static bool Same(byte[] a, byte[] file, int at) { for (int i = 0; i < 32; i++) if (a[i] != file[at + i]) return false; return true; }

	public static string Run(string map, string patch)
	{
		var p = File.ReadAllBytes(patch);
		if (p[0] != 'P' || p[1] != 'K' || p[2] != 'D' || p[3] != 'P') throw new Exception("El parche no es valido");
		var data = File.ReadAllBytes(map);
		using (var sha = SHA256.Create())
		{
			var hash = sha.ComputeHash(data);
			if (Same(hash, p, 36)) return "El mapa ya tenia el salon: no se ha tocado nada.";
			if (!Same(hash, p, 4)) throw new Exception("El mapa ha cambiado desde que se preparo el parche. No se ha tocado nada.");
			var ms = new MemoryStream(data.Length + p.Length);
			int n = BitConverter.ToInt32(p, 68), at = 72, last = 0;
			for (int i = 0; i < n; i++)
			{
				int pos = BitConverter.ToInt32(p, at), del = BitConverter.ToInt32(p, at + 4), len = BitConverter.ToInt32(p, at + 8);
				ms.Write(data, last, pos - last);
				ms.Write(p, at + 12, len);
				last = pos + del;
				at += 12 + len;
			}
			ms.Write(data, last, data.Length - last);
			var result = ms.ToArray();
			if (!Same(sha.ComputeHash(result), p, 36)) throw new Exception("El resultado no es el esperado. No se ha tocado nada.");
			string backup = map + ".bak-" + DateTime.Now.ToString("yyyyMMdd-HHmmss");
			File.Copy(map, backup);
			File.WriteAllBytes(map + ".new", result);
			if (!Same(sha.ComputeHash(File.ReadAllBytes(map + ".new")), p, 36)) throw new Exception("No se ha guardado bien. El mapa sigue como estaba.");
			File.Copy(map + ".new", map, true); File.Delete(map + ".new");
			return "Salon puesto en el mapa. Copia: " + Path.GetFileName(backup);
		}
	}
}
