-- Whitney, gimnasio 3 de Johto (Ciudad Trigal, tipo Normal). Combate comun en johto_lider.lua; vida y dano igualados con los de Falkner.
JOHTO_LEADER = {
	key = "whitney", badge = "plainBadge",
	spot = Position(2483, 1234, 7), area = {x0 = 2477, y0 = 1223, x1 = 2492, y1 = 1244, z = 7},
	pokemons = {
		{name = "Girafarig", level = 126, hp = 4.6, damage = 1.83},
		{name = "Wigglytuff", level = 127, hp = 3.26, damage = 1.88},
		{name = "Granbull", level = 128, hp = 4.06, damage = 2.0},
		{name = "Ursaring", level = 129, hp = 4.06, damage = 2.0},
		{name = "Shiny Miltank", level = 130, hp = 2.91, damage = 1.8},
	},
}
dofile("data/npc/scripts/johto_lider.lua")
