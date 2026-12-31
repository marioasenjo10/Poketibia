-- Bugsy, gimnasio 2 de Johto (Pueblo Azalea, tipo Bicho). Combate comun en johto_lider.lua; vida y dano igualados con los de Falkner.
JOHTO_LEADER = {
	key = "bugsy", badge = "hiveBadge",
	spot = Position(2597, 1404, 7), area = {x0 = 2588, y0 = 1397, x1 = 2606, y1 = 1412, z = 7},
	pokemons = {
		{name = "Ariados", level = 121, hp = 4.6, damage = 2.0},
		{name = "Yanmega", level = 122, hp = 4.65, damage = 1.61},
		{name = "Pinsir", level = 123, hp = 4.79, damage = 2.0},
		{name = "Heracross", level = 124, hp = 4.31, damage = 2.0},
		{name = "Shiny Scizor", level = 125, hp = 3.95, damage = 1.8},
	},
}
dofile("data/npc/scripts/johto_lider.lua")
