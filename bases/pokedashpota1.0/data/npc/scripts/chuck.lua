-- Chuck, gimnasio 5 de Johto (Ciudad Orquidea, tipo Lucha). Combate comun en johto_lider.lua; vida y dano igualados con los de Falkner.
JOHTO_LEADER = {
	key = "chuck", badge = "stormBadge",
	spot = Position(2170, 1184, 7), area = {x0 = 2164, y0 = 1177, x1 = 2176, y1 = 1192, z = 7},
	pokemons = {
		{name = "Primeape", level = 136, hp = 4.79, damage = 2.0},
		{name = "Breloom", level = 137, hp = 4.98, damage = 2.0},
		{name = "Hariyama", level = 138, hp = 3.21, damage = 2.0},
		{name = "Machamp", level = 139, hp = 4.06, damage = 2.0},
		{name = "Shiny Poliwrath", level = 140, hp = 3.06, damage = 1.76},
	},
}
dofile("data/npc/scripts/johto_lider.lua")
