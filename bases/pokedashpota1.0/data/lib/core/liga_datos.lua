-- Adornos de las cinco salas de la Liga (Alto Mando y campeon) y gimnasios de Johto. Mismo formato que salas_datos.lua:
-- los coloca decorateGymRooms() en globalevents/scripts/startup.lua al arrancar; el mapa no se toca.
-- Solo van pegados a las paredes: el centro, el lider y la casilla de llegada quedan libres.
for _, room in ipairs({
	{ -- Lorelei
		margin = 0, x = 245, y = 1067, z = 7, w = 11, h = 10, grounds = {}, remove = {}, fill = {},
		items = {{8634, 245, 1067}, {8634, 250, 1067}, {8634, 255, 1067}, {8634, 245, 1076}, {8634, 255, 1076}, {8633, 247, 1067}, {8633, 253, 1067}, {8633, 250, 1076}},
	},
	{ -- Bruno
		margin = 0, x = 230, y = 1067, z = 7, w = 11, h = 10, grounds = {}, remove = {}, fill = {},
		items = {{14795, 230, 1067}, {14795, 240, 1067}, {14795, 230, 1076}, {14795, 240, 1076}, {12336, 233, 1067}, {12336, 235, 1067}, {12336, 237, 1067}, {12336, 235, 1076}},
	},
	{ -- Agatha
		margin = 0, x = 215, y = 1067, z = 7, w = 11, h = 10, grounds = {}, remove = {}, fill = {},
		items = {{11809, 215, 1067}, {11809, 225, 1067}, {11809, 220, 1076}, {11810, 218, 1067}, {11810, 222, 1067}, {11810, 215, 1076}, {11810, 225, 1076}, {12037, 220, 1067}, {17553, 216, 1075}, {17553, 224, 1068}, {17553, 223, 1075}},
	},
	{ -- Lance
		margin = 0, x = 200, y = 1067, z = 7, w = 11, h = 10, grounds = {}, remove = {}, fill = {},
		items = {{14790, 200, 1067}, {14790, 203, 1067}, {14790, 207, 1067}, {14790, 210, 1067}, {47329, 205, 1067}, {47329, 200, 1076}, {47329, 210, 1076}},
	},
	{ -- Blue
		margin = 0, x = 185, y = 1067, z = 7, w = 11, h = 10, grounds = {}, remove = {}, fill = {},
		items = {{12175, 185, 1067}, {12175, 195, 1067}, {12175, 185, 1076}, {12175, 195, 1076}, {14791, 189, 1067}, {14791, 191, 1067}, {12173, 187, 1067}, {12173, 193, 1067}},
	},
	-- Gimnasios de Johto
	{ -- Falkner (Ciudad Malva): el suelo 8048 es un dibujo de una pieza (tools/visual/salas.zip)
		margin = 0, floor = 8048, x = 2851, y = 1158, z = 7, w = 9, h = 18, grounds = {471}, remove = {3188, 3189, 3218, 3766}, fill = {},
		items = {{8634, 2851, 1163}, {8634, 2859, 1163}, {8633, 2851, 1167}, {8633, 2859, 1167}, {14791, 2853, 1158}, {14791, 2857, 1158}},
	},
	-- Los otros siete: una pista de 9x7 en mitad de la sala que ya habia (dibujos: tools/visual/salas.zip, pistas.py)
	{ -- Bugsy (Pueblo Azalea)
		margin = 0, floor = 8049, x = 2593, y = 1399, z = 7, w = 9, h = 7, grounds = {3263}, remove = {1285, 2700, 2701, 2702, 2769, 2773, 2775, 2777, 2780, 3611, 3612, 3614, 6216, 7024, 7536, 7538, 7541, 7543, 7554, 7720}, fill = {},
		items = {},
	},
	{ -- Whitney (Ciudad Trigal)
		margin = 0, floor = 8050, x = 2479, y = 1229, z = 7, w = 9, h = 7, grounds = {34737}, remove = {}, fill = {},
		items = {{12175, 2478, 1228}, {12174, 2480, 1228}, {12174, 2486, 1228}, {12175, 2488, 1228}, {12175, 2478, 1236}, {12174, 2480, 1236}, {12174, 2486, 1236}, {12175, 2488, 1236}},
	},
	{ -- Morty (Ciudad Iris)
		margin = 0, floor = 8051, x = 2711, y = 988, z = 7, w = 9, h = 7, grounds = {3169}, remove = {}, fill = {},
		items = {},
	},
	{ -- Chuck (Ciudad Orquidea)
		margin = 0, floor = 8052, x = 2166, y = 1179, z = 7, w = 9, h = 7, grounds = {34836}, remove = {}, fill = {},
		items = {},
	},
	{ -- Jasmine (Ciudad Olivo)
		margin = 0, floor = 8913, x = 2314, y = 1124, z = 7, w = 9, h = 7, grounds = {407}, remove = {}, fill = {},
		items = {},
	},
	{ -- Pryce (Pueblo Caoba)
		margin = 0, floor = 8914, x = 2917, y = 995, z = 7, w = 9, h = 7, grounds = {671, 6683, 6684, 6685, 6686}, remove = {2698, 6610, 6715, 6717, 7011, 7145, 7146, 7147, 7148, 7149, 7150, 7151, 7152, 7153, 7154, 7155, 7156, 7720}, fill = {},
		items = {},
	},
	{ -- Clair (Ciudad Endrino)
		margin = 0, floor = 8915, x = 3105, y = 920, z = 7, w = 9, h = 7, grounds = {103, 4407, 4408, 4409, 4410, 4412, 4413, 4415, 4416, 4418, 4419, 4420}, remove = {4514, 4515, 4516, 4523, 4525, 24478}, fill = {},
		items = {},
	},
	{ -- Clair: la franja de tierra que quedaba al lado de la pista
		margin = 0, floor = 4415, x = 3104, y = 921, z = 7, w = 1, h = 5, grounds = {103}, remove = {4517, 4522, 4524, 24161}, fill = {}, items = {},
	},
}) do
	GYM_ROOMS[#GYM_ROOMS + 1] = room
end
