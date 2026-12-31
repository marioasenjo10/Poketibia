-- Clair, gimnasio 8 de Johto (Ciudad Endrino, tipo Dragon). Combate comun en johto_lider.lua; vida y dano igualados con los de Falkner.
JOHTO_LEADER = {
	key = "clair", badge = "risingBadge",
	spot = Position(3109, 925, 7), area = {x0 = 3102, y0 = 919, x1 = 3115, y1 = 934, z = 7},
	pokemons = {
		{name = "Altaria", level = 152, hp = 4.45, damage = 2.0},
		{name = "Flygon", level = 153, hp = 4.31, damage = 1.94},
		{name = "Salamence", level = 154, hp = 3.95, damage = 1.65},
		{name = "Dragonite", level = 155, hp = 4.04, damage = 1.73},
		{name = "Shiny Kingdra", level = 156, hp = 3.67, damage = 1.29},
	},
}
dofile("data/npc/scripts/johto_lider.lua")
