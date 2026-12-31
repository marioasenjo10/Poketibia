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
}) do
	GYM_ROOMS[#GYM_ROOMS + 1] = room
end
