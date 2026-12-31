-- Pryce, gimnasio 7 de Johto (Pueblo Caoba, tipo Hielo). Combate comun en johto_lider.lua; vida y dano igualados con los de Falkner.
JOHTO_LEADER = {
	key = "pryce", badge = "glacierBadge",
	spot = Position(2921, 1000, 7), area = {x0 = 2914, y0 = 990, x1 = 2933, y1 = 1009, z = 7},
	pokemons = {
		{name = "Dewgong", level = 146, hp = 4.06, damage = 2.0},
		{name = "Cloyster", level = 147, hp = 5.43, damage = 1.88},
		{name = "Weavile", level = 148, hp = 5.15, damage = 2.0},
		{name = "Mamoswine", level = 149, hp = 4.11, damage = 2.0},
		{name = "Shiny Lapras", level = 150, hp = 2.2, damage = 1.45},
	},
}
dofile("data/npc/scripts/johto_lider.lua")
