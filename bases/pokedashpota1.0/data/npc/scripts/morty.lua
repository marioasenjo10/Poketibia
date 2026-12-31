-- Morty, gimnasio 4 de Johto (Ciudad Iris, tipo Fantasma). Combate comun en johto_lider.lua; vida y dano igualados con los de Falkner.
JOHTO_LEADER = {
	key = "morty", badge = "fogBadge",
	spot = Position(2715, 993, 7), area = {x0 = 2707, y0 = 986, x1 = 2722, y1 = 1001, z = 7},
	pokemons = {
		{name = "Dusclops", level = 131, hp = 6, damage = 2.0},
		{name = "Banette", level = 132, hp = 4.82, damage = 1.9},
		{name = "Mismagius", level = 133, hp = 5.37, damage = 1.69},
		{name = "Drifblim", level = 134, hp = 3.52, damage = 1.83},
		{name = "Shiny Gengar", level = 135, hp = 4.58, damage = 1.0},
	},
}
dofile("data/npc/scripts/johto_lider.lua")
