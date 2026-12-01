using System;
using System.Collections.Generic;
using System.IO;

// Deja cada orbe de evolucion (orb_ids.txt: "id plantilla destino") como una copia completa del orbe de su
// rareza (plantillas 46001-46007): dibujo y propiedades (apilable, sin animacion) en Tibia.dat e items.otb. A los
// que ya existen se les sustituye la entrada (algunos eran animados y no se apilaban); los que faltan se crean.
// No anade dibujos: Tibia.spr no cambia.
public static class OrbIds
{
	public static string Run(string datPath, string otbPath, string planPath, bool dryRun)
	{
		var otb = Otb.Load(otbPath);
		var dat = Dat.Load(datPath);
		var swaps = new SortedDictionary<int, KeyValuePair<DatThing, byte[]>>();
		var entries = new List<byte[]>();
		var newItems = new List<OtbItem>();
		int repointed = 0;
		foreach (var line in File.ReadAllLines(planPath))
		{
			if (line.Trim().Length == 0) continue;
			var f = line.Split(new[] { ' ' }, 3);
			int id = int.Parse(f[0]), templateId = int.Parse(f[1]);
			var template = otb.FindByServerId(templateId);
			if (template == null) throw new Exception("No existe la plantilla " + templateId);
			var model = dat.Items[template.ClientId];
			var entry = new byte[model.End - model.Start];
			Array.Copy(dat.Data, model.Start, entry, 0, entry.Length);
			var item = otb.FindByServerId(id);
			if (item != null)
			{
				if (item.ClientId == template.ClientId) throw new Exception("El objeto " + id + " comparte dibujo con la plantilla");
				var thing = dat.Items[item.ClientId];
				if (thing.Width != 1 || thing.Height != 1) throw new Exception("Dibujo inesperado en " + id);
				swaps.Add(thing.Start, new KeyValuePair<DatThing, byte[]>(thing, entry));
				item.Flags = template.Flags;
				item.Group = template.Group;
				repointed++;
				continue;
			}
			entries.Add(entry);
			var copy = template.Clone();
			copy.ServerId = id;
			copy.ClientId = dat.ItemCount + entries.Count;
			newItems.Add(copy);
		}
		// Tibia.dat con las entradas sustituidas (en orden de posicion)
		var rebuilt = new MemoryStream();
		int last = 0;
		foreach (var swap in swaps)
		{
			rebuilt.Write(dat.Data, last, swap.Key - last);
			rebuilt.Write(swap.Value.Value, 0, swap.Value.Value.Length);
			last = swap.Value.Key.End;
		}
		rebuilt.Write(dat.Data, last, dat.Data.Length - last);
		var data = rebuilt.ToArray();
		var log = string.Format("{0} orbes cambiados y {1} creados", repointed, newItems.Count);
		if (dryRun) return log + ". Prueba OK (no se ha modificado nada).";

		string stamp = DateTime.Now.ToString("yyyyMMdd-HHmmss");
		using (new FileStream(datPath, FileMode.Open, FileAccess.ReadWrite, FileShare.None)) { }
		foreach (var path in new[] { datPath, otbPath }) File.Copy(path, path + ".bak-" + stamp);
		// primero las sustituciones y sobre ese fichero se anaden las entradas nuevas
		File.WriteAllBytes(datPath + ".new", data);
		var patched = Dat.Load(datPath + ".new");
		patched.Save(datPath + ".new2", entries);
		otb.Items.AddRange(newItems);
		otb.Save(otbPath + ".new");
		if (Dat.Load(datPath + ".new2").ItemCount != dat.ItemCount + entries.Count) throw new Exception("Tibia.dat no se ha guardado bien");
		var check = Otb.Load(otbPath + ".new");
		foreach (var added in newItems)
			if (check.FindByServerId(added.ServerId) == null) throw new Exception("items.otb no se ha guardado bien");
		File.Copy(datPath + ".new2", datPath, true);
		File.Copy(otbPath + ".new", otbPath, true);
		foreach (var temp in new[] { datPath + ".new", datPath + ".new2", otbPath + ".new" }) File.Delete(temp);
		return log + ". Guardado. Copias: *.bak-" + stamp;
	}
}
