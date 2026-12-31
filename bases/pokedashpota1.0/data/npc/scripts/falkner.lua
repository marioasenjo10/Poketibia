-- Falkner, primer gimnasio de Johto (Ciudad Malva, tipo Volador). Se llega tras la Liga, sobre el nivel 120.
-- Misma medida que el campeon de Kanto (blue.lua), con un Pokemon menos.
JOHTO_LEADER = {
	key = "falkner", badge = "zephyrBadge",
	spot = Position(2855, 1166, 7), area = {x0 = 2851, y0 = 1158, x1 = 2859, y1 = 1175, z = 7},
	pokemons = {
		{name = "Noctowl", level = 116, hp = 4.5, damage = 2.0},
		{name = "Xatu", level = 117, hp = 4.5, damage = 2.0},
		{name = "Fearow", level = 118, hp = 4.5, damage = 2.0},
		{name = "Skarmory", level = 119, hp = 4.5, damage = 2.0},
		{name = "Shiny Pidgeot", level = 120, hp = 3.25, damage = 1.8},
	},
}
dofile("data/npc/scripts/johto_lider.lua")
