-- Lance, campeon de la Liga de Johto (tipo Dragon). Combate comun en johto_alto.lua.
JOHTO_ELITE = {
	key = "lancej", room = 5,
	pokemons = {
		{name = "Gyarados", level = 154, hp = 3.95, damage = 1.5},
		{name = "Aerodactyl", level = 154, hp = 4.31, damage = 2.0},
		{name = "Charizard", level = 155, hp = 4.35, damage = 1.58},
		{name = "Garchomp", level = 155, hp = 4.15, damage = 1.94},
		{name = "Kingdra", level = 156, hp = 4.45, damage = 1.78},
		{name = "Shiny Dragonite", level = 157, hp = 3.03, damage = 1.23},
	},
}
dofile("data/npc/scripts/johto_alto.lua")
