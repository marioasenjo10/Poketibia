-- Jasmine, gimnasio 6 de Johto (Ciudad Olivo, tipo Acero). Combate comun en johto_lider.lua; vida y dano igualados con los de Falkner.
JOHTO_LEADER = {
	key = "jasmine", badge = "mineralBadge",
	spot = Position(2318, 1129, 7), area = {x0 = 2313, y0 = 1121, x1 = 2325, y1 = 1137, z = 7},
	pokemons = {
		{name = "Magnezone", level = 141, hp = 4.38, damage = 1.52},
		{name = "Bastiodon", level = 142, hp = 4.73, damage = 2.0},
		{name = "Aggron", level = 143, hp = 3.91, damage = 2.0},
		{name = "Metagross", level = 144, hp = 3.66, damage = 1.78},
		{name = "Shiny Steelix", level = 145, hp = 3.12, damage = 1.8},
	},
}
dofile("data/npc/scripts/johto_lider.lua")
