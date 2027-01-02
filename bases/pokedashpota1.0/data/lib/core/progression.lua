-- Progresion del inicio del juego (estilo serie Pokemon):
--   * el jugador nuevo aparece en Pueblo Paleta, sin Pokemon, junto al Profesor Oak
--   * Oak le deja elegir entre Bulbasaur, Charmander, Squirtle y Pikachu (ventanas con botones)
--   * tareas de historia encadenadas (panel "Tareas" del cliente, opcode 90)
--   * tope de nivel hasta ganar la medalla del gimnasio que toca
-- Solo afecta a personajes creados con este sistema (storage PROGRESSION_STORAGE = 1):
-- los personajes que ya existian siguen igual.

progressionNewStartEnabled = true
progressionIntroScene = true -- intro con ilustraciones en el cliente (game_intro); false = ventanas modales

PROGRESSION_STORAGE = 96000        -- 1 = personaje con la progresion nueva
PROGRESSION_STARTER_STORAGE = 96001 -- 1 = ya tiene su Pokemon inicial
PROGRESSION_CAPMSG_STORAGE = 96002  -- os.time() del ultimo aviso de tope de nivel
PROGRESSION_TASK_STATE = 96100     -- + indice de tarea: 1 activa, 2 completada
PROGRESSION_TASK_PROGRESS = 96300  -- + indice de tarea: progreso (capturas...)

OPCODE_TASKS = 90
OPCODE_TASK_DONE = 92 -- ventana de "mision completada" + la siguiente (cliente: game_tasks)

-- aspecto de quien da cada mision (para la ventana): el principio del texto "giver" -> outfit del NPC
progressionGiverOutfits = {
	{prefix = "Profesor Oak", look = {1987}},
	{prefix = "Profesor Elm", look = {2029}},
	{prefix = "Julie", look = {3918}},
	{prefix = "Brock", look = {2593}},
	{prefix = "Misty", look = {2715}},
	{prefix = "Teniente Surge", look = {2602}},
	{prefix = "Erika", look = {2598}},
	{prefix = "Sabrina", look = {2601}},
	{prefix = "Koga", look = {2595}},
	{prefix = "Blaine", look = {2591}},
	{prefix = "Giovanni", look = {2600}},
	{prefix = "Falkner", look = {2592}},
	{prefix = "Bugsy", look = {2594}},
	{prefix = "Whitney", look = {2596}},
	{prefix = "Morty", look = {2597}},
	{prefix = "Chuck", look = {2603}},
	{prefix = "Jasmine", look = {2604}},
	{prefix = "Pryce", look = {2605}},
	{prefix = "Clair", look = {2606}},
	{prefix = "Coralia", look = {1971, 95, 86, 86, 95}},
	{prefix = "Telmo", look = {3223}},
	{prefix = "Nela", look = {679}},
	{prefix = "Aurora", look = {490}},
	{prefix = "Yago", look = {2011, 114, 88, 114, 114}},
	{prefix = "Fermin", look = {591}},
	{prefix = "Anselmo", look = {562}},
	{prefix = "Ramiro", look = {408}},
	{prefix = "Marisol", look = {1971, 95, 113, 114, 95}},
	{prefix = "Jacinto", look = {562}},
	{prefix = "Olga", look = {679}},
	{prefix = "Arno", look = {1982, 78, 120, 121, 114}},
	{prefix = "Lidia", look = {490}},
	{prefix = "Noa", look = {1978, 78, 86, 86, 115}},
	{prefix = "Elias", look = {591}},
	{prefix = "Bastian", look = {1977, 79, 0, 86, 114}},
	{prefix = "Irene", look = {1984, 78, 79, 114, 115}},
}
OPCODE_INTRO = 91 -- escena de Oak en el cliente (modules/game_intro)

-- Posicion del Profesor Oak (map-spawn.xml) y ciudad inicial
progressionOakPosition = Position(720, 1193, 7)
progressionStartTown = "pallet"

-- Pokemon iniciales: nombre, tipo y descripcion corta para la ventana de eleccion
progressionStarters = {
	{name = "Bulbasaur", types = "Planta/Veneno", text = "Resistente y facil de llevar. Buena opcion contra Brock."},
	{name = "Charmander", types = "Fuego", text = "Mucho dano, pero contra los Pokemon de Roca lo pasara mal."},
	{name = "Squirtle", types = "Agua", text = "Defensa alta y equilibrado. El mas comodo contra Brock."},
	{name = "Pikachu", types = "Electrico", text = "Rapido y valiente. La electricidad no afecta a los de tipo Tierra."},
}
progressionStarterItems = {
	{id = 26662, count = 100}, -- poke balls
	{id = 27642, count = 20},  -- pociones
}

-- Tope de nivel: hasta tener la medalla no se pasa de maxLevel
progressionLevelCaps = {
	{badge = "boulderBadge", maxLevel = 20, medal = "Medalla Roca", leader = "Brock", city = "Ciudad Plateada"},
	{badge = "cascadeBadge", maxLevel = 30, medal = "Medalla Cascada", leader = "Misty", city = "Ciudad Celeste"},
	{badge = "thunderBadge", maxLevel = 40, medal = "Medalla Trueno", leader = "el Teniente Surge", city = "Ciudad Carmin"},
	{badge = "rainbowBadge", maxLevel = 50, medal = "Medalla Arcoiris", leader = "Erika", city = "Ciudad Azulona"},
	{badge = "marshBadge", maxLevel = 60, medal = "Medalla Pantano", leader = "Sabrina", city = "Ciudad Azafran"},
	{badge = "soulBadge", maxLevel = 70, medal = "Medalla Alma", leader = "Koga", city = "Ciudad Fucsia"},
	{badge = "volcanoBadge", maxLevel = 80, medal = "Medalla Volcan", leader = "Blaine", city = "Isla Canela"},
	{badge = "earthBadge", maxLevel = 90, medal = "Medalla Tierra", leader = "Giovanni", city = "Ciudad Verde"},
}

-- La experiencia (derrotas y capturas) esta en lib/core/experience.lua

-- Gimnasios de Kanto en orden: el primero sin medalla sale en el mapa como "siguiente gimnasio".
-- No es el orden oficial: Sabrina va antes que Koga porque Ciudad Fucsia queda muy lejos.
-- (opcode 75, cliente game_minimap). npc = nombre del lider en map-spawn.xml.
progressionGyms = {
	{badge = "boulderBadge", npc = "Brock", leader = "Brock", city = "Ciudad Plateada", medal = "Medalla Roca", type = "Roca"},
	{badge = "cascadeBadge", npc = "Misty", leader = "Misty", city = "Ciudad Celeste", medal = "Medalla Cascada", type = "Agua"},
	{badge = "thunderBadge", npc = "Lt. Surge", leader = "Teniente Surge", city = "Ciudad Carmin", medal = "Medalla Trueno", type = "Electrico"},
	{badge = "rainbowBadge", npc = "Erika", leader = "Erika", city = "Ciudad Azulona", medal = "Medalla Arcoiris", type = "Planta"},
	{badge = "marshBadge", npc = "Sabrina", leader = "Sabrina", city = "Ciudad Azafran", medal = "Medalla Pantano", type = "Psiquico"},
	{badge = "soulBadge", npc = "Koga", leader = "Koga", city = "Ciudad Fucsia", medal = "Medalla Alma", type = "Veneno"},
	{badge = "volcanoBadge", npc = "Blaine", leader = "Blaine", city = "Isla Canela", medal = "Medalla Volcan", type = "Fuego"},
	{badge = "earthBadge", npc = "Giovanni", leader = "Giovanni", city = "Ciudad Verde", medal = "Medalla Tierra", type = "Tierra"},
	-- con las 8 medallas, la marca del mapa senala la entrada de la Liga
	{badge = "indigoLeague", npc = "League Doorman", leader = "Liga Pokemon", city = "Meseta Anil", medal = "Alto Mando y campeon", type = ""},
	-- Johto: despues de la Liga
	{badge = "zephyrBadge", npc = "Falkner", leader = "Falkner", city = "Ciudad Malva", medal = "Medalla Cefiro", type = "Volador"},
	{badge = "hiveBadge", npc = "Bugsy", leader = "Bugsy", city = "Pueblo Azalea", medal = "Medalla Colmena", type = "Bicho"},
	{badge = "plainBadge", npc = "Whitney", leader = "Whitney", city = "Ciudad Trigal", medal = "Medalla Llanura", type = "Normal"},
	{badge = "fogBadge", npc = "Morty", leader = "Morty", city = "Ciudad Iris", medal = "Medalla Niebla", type = "Fantasma"},
	{badge = "stormBadge", npc = "Chuck", leader = "Chuck", city = "Ciudad Orquidea", medal = "Medalla Tormenta", type = "Lucha"},
	{badge = "mineralBadge", npc = "Jasmine", leader = "Jasmine", city = "Ciudad Olivo", medal = "Medalla Mineral", type = "Acero"},
	{badge = "glacierBadge", npc = "Pryce", leader = "Pryce", city = "Pueblo Caoba", medal = "Medalla Glaciar", type = "Hielo"},
	{badge = "risingBadge", npc = "Clair", leader = "Clair", city = "Ciudad Endrino", medal = "Medalla Dragon", type = "Dragon"},
	{badge = "johtoLeague", npc = "Guardia de la Liga", leader = "Liga de Johto", city = "Ciudad Endrino", medal = "Alto Mando y campeon", type = ""},
}

-- medallas que faltan para entrar en una Liga ("indigoLeague" o "johtoLeague"): las que van en la lista justo antes que ella.
-- Cada region cuenta solo las suyas
function progressionMissingBadges(player, league)
	local missing = {}
	for _, gym in ipairs(progressionGyms) do
		if gym.badge == league then
			return missing
		elseif gym.badge:find("League") then
			missing = {} -- empieza otra region
		elseif quests[gym.badge] and player:getStorageValue(quests[gym.badge].prizes[1].uid) <= 0 then
			missing[#missing + 1] = TPhrase(player, gym.medal)
		end
	end
	return missing
end

-- Tareas de historia, en orden. kind: talk | reach | catch | defeat | badge
--   catch: species = {nombres} o types = {tipos}; count = cuantas capturas
--   defeat: species = {nombres} y/o types = {tipos} (sin ninguno vale cualquier salvaje); count = cuantas derrotas
--     area = {fromX, toX, fromY, toY, fromZ, toZ}: solo cuentan los derrotados dentro
--   (en catch y defeat con types, species sirve tambien para los puntos de "Ver en el mapa")
--   reach: town = parte del nombre de la ciudad (minusculas)
--   badge: badge = clave en quests (newfunctions.lua)
-- reward: exp, money (banco) e items {id, count}
-- map (opcional): puntos para el boton "Ver en el mapa" del panel de Tareas, {{x, y, z, texto}}.
--   Sin map: catch/defeat con species usan los spawns de la Pokedex y reach la ciudad.
-- optional = true: se activa junto con la siguiente principal (el gimnasio); da su recompensa si se hace,
--   y si se gana al lider antes, se cierra sin recompensa. Los entrenamientos de antes de cada gimnasio.
-- IMPORTANTE: las tareas nuevas van siempre al FINAL (el indice es la clave guardada en storage).
progressionTasks = {
	{
		id = "oak_lab", kind = "talk", giver = "Profesor Oak",
		title = "El laboratorio del Profesor Oak",
		text = "Habla con el Profesor Oak en su laboratorio de Pueblo Paleta. Tiene algo importante para ti.",
		rewardText = "Tu primer Pokemon, 100 Poke Balls y 20 pociones",
		map = {{720, 1193, 7, "Profesor Oak"}},
	},
	{
		id = "julie_meet", kind = "talk", npc = "Julie", giver = "Profesor Oak",
		title = "Conoce a Julie",
		text = "Julie, del club de capturadores, esta en el Centro Pokemon de Pueblo Paleta. Ella te ensenara a capturar Pokemon. Ve a hablar con ella (di hola).",
		reward = {exp = 500},
		map = {{690, 1190, 7, "Julie"}},
	},
	{
		id = "julie_rattata", kind = "catch", species = {"Rattata"}, count = 2, giver = "Julie, del club de capturadores",
		title = "Primeras capturas",
		text = "Debilita a un Rattata y lanzale una Poke Ball. Captura 2. Corretean por la hierba de las afueras de Pueblo Paleta.",
		reward = {exp = 2000, money = 600, items = {{id = 26662, count = 80}, {id = 27645, count = 3}}},
	},
	{
		id = "julie_bellsprout", kind = "catch", species = {"Bellsprout"}, count = 2, giver = "Julie, del club de capturadores",
		title = "Captura plantas",
		text = "Captura 2 Bellsprout. Crecen en la hierba alrededor de Pueblo Paleta y en la Ruta 2.",
		reward = {exp = 2500, money = 900, items = {{id = 26660, count = 30}}},
		onComplete = function(player)
			-- el NPC Julie pasa directamente a sus tareas diarias
			if player:getStorageValue(storageCatchQuest) < 2 then
				player:setStorageValue(storageCatchQuest, 2)
			end
		end,
	},
	{
		id = "go_viridian", kind = "reach", town = "viridian", giver = "Profesor Oak",
		title = "Rumbo a Ciudad Verde",
		text = "Ya sabes capturar. Sal de Pueblo Paleta por la Ruta 1, hacia el norte, hasta llegar a Ciudad Verde.",
		reward = {exp = 2500, money = 500},
	},
	{
		-- desactivada: justo despues de capturar 2 Bellsprout pedia otro Pokemon de tipo Planta/Agua...
		-- Se deja en la lista (con disabled) para no mover los indices de las tareas guardadas.
		id = "oak_counter", disabled = true, kind = "catch", types = {"water", "grass", "fighting", "ground"}, count = 1, giver = "Profesor Oak",
		title = "Preparate para Brock",
		text = "Brock, el Lider de Ciudad Plateada, usa Pokemon de tipo Roca. Captura un Pokemon de tipo Agua, Planta, Lucha o Tierra (Bellsprout, Oddish, Mankey, Sandshrew...).",
		reward = {exp = 5000, money = 500},
	},
	{
		id = "forest_defeat", kind = "defeat", count = 15, giver = "Guardabosques del Bosque Verde",
		title = "Limpia el Bosque Verde",
		text = "Los Pokemon salvajes del Bosque Verde estan muy alterados. Derrota a 15 en la Ruta 2 o en el bosque, camino de Ciudad Plateada.",
		reward = {exp = 5000, money = 800, items = {{id = 27642, count = 10}, {id = 27645, count = 3}}},
		map = {{752, 1008, 7, "Bosque Verde", "Weedle"}, {670, 950, 7, "Bosque Verde", "Caterpie"}},
	},
	{
		id = "go_pewter", kind = "reach", town = "pewter", giver = "Profesor Oak",
		title = "Ciudad Plateada",
		text = "Sigue hacia el norte por la Ruta 2 y el Bosque Verde hasta Ciudad Plateada.",
		reward = {exp = 4000, money = 1000},
	},
	{
		id = "pewter_geodude", optional = true, kind = "defeat", species = {"Geodude"}, count = 15, giver = "Brock, Lider de Gimnasio",
		title = "Entrenamiento de roca",
		text = "Antes de retarme, demuestra que sabes luchar contra el tipo Roca: derrota 15 Geodude en los alrededores de Ciudad Plateada. Pulsa Ver en el mapa para saber donde estan. (Si te ves fuerte, puedes retar a Brock directamente.)",
		reward = {exp = 10000, money = 1000},
	},
	{
		id = "brock", kind = "badge", badge = "boulderBadge", giver = "Brock, Lider de Gimnasio",
		title = "La Medalla Roca",
		text = "Desafia a Brock en el Gimnasio de Ciudad Plateada. Sus Pokemon son Geodude y Onix. Recomendado: nivel 18-20 y un Pokemon de tipo Agua, Planta o Lucha.",
		reward = {exp = 0, money = 3000},
		rewardText = "Medalla Roca, 1 sobre de cartas, 1 piedra roca, sin tope de nivel 20 y +5% de dano y defensa a tus Pokemon de tipo Roca",
		map = {{703, 825, 7, "Brock, Gimnasio de Ciudad Plateada"}},
	},
	-- ===== Ruta a Ciudad Celeste (Misty) =====
	{
		id = "mtmoon_clefairy", kind = "catch", species = {"Clefairy"}, count = 1, giver = "Profesor Oak",
		title = "La leyenda de Mt. Moon",
		text = "Dicen que unos Pokemon llegaron de la luna y viven en los prados al este de Ciudad Plateada, camino de Mt. Moon. Captura un Clefairy. Pulsa Ver en el mapa para saber donde buscar.",
		reward = {exp = 20000, money = 1500, items = {{id = 26660, count = 40}}},
	},
	{
		id = "go_cerulean", kind = "reach", town = "cerulean", giver = "Profesor Oak",
		title = "Rumbo a Ciudad Celeste",
		text = "Cruza Mt. Moon y sigue por la Ruta 4 hacia el este hasta Ciudad Celeste. Alli te espera Misty, la Lider de Gimnasio.",
		reward = {exp = 20000, money = 1500, items = {{id = 27642, count = 15}, {id = 27645, count = 3}}},
	},
	{
		id = "cerulean_psyduck", optional = true, kind = "defeat", species = {"Psyduck"}, count = 15, giver = "Misty, Lider de Gimnasio",
		title = "Entrenamiento de agua",
		text = "Antes de retarme, demuestra que sabes plantar cara al tipo Agua: derrota 15 Psyduck en los alrededores de Ciudad Celeste. Pulsa Ver en el mapa para saber donde estan. (Si te ves fuerte, puedes retar a Misty directamente.)",
		reward = {exp = 30000, money = 2000},
	},
	{
		id = "misty", kind = "badge", badge = "cascadeBadge", giver = "Misty, Lider de Gimnasio",
		title = "La Medalla Cascada",
		text = "Desafia a Misty en el Gimnasio de Ciudad Celeste. Sus Pokemon son Shiny Staryu, Golduck, Quagsire y Starmie. Recomendado: nivel 30 y Pokemon de tipo Planta o Electrico (ojo: Quagsire es inmune a la electricidad).",
		reward = {exp = 0, money = 5000},
		rewardText = "Medalla Cascada, 1 piedra agua, sin tope de nivel 30 y +5% de dano y defensa a tus Pokemon de tipo Agua",
		map = {{1098, 900, 7, "Misty, Gimnasio de Ciudad Celeste"}},
	},
	-- ===== Ruta a Ciudad Carmin (Teniente Surge) =====
	{
		id = "cerulean_ground", kind = "catch", species = {"Diglett", "Sandshrew"}, count = 1, giver = "Profesor Oak",
		title = "Tierra contra el rayo",
		text = "El siguiente Lider, el Teniente Surge, usa Pokemon de tipo Electrico, y a los de tipo Tierra la electricidad no les hace nada. Al este de Ciudad Celeste hay muchos Diglett y Sandshrew: captura uno. Pulsa Ver en el mapa para saber donde estan.",
		reward = {exp = 41000, money = 2000, items = {{id = 26660, count = 20}}},
	},
	{
		id = "go_vermilion", kind = "reach", town = "vermilion", giver = "Profesor Oak",
		title = "Rumbo a Ciudad Carmin",
		text = "Ve hacia el sur, pasando por Ciudad Azafran, hasta Ciudad Carmin, el gran puerto de Kanto. Alli esta el gimnasio del Teniente Surge. Lleva un Spearow: en el Centro Pokemon de Carmin, el pescador Ramon lo cambia por su Farfetch'd, que puede llevarte volando.",
		reward = {exp = 41000, money = 2000, items = {{id = 27643, count = 15}, {id = 27645, count = 5}}},
	},
	{
		-- opensWith: se abre a la vez que "Rumbo a Ciudad Carmin" (la Central esta de camino), no con el gimnasio
		id = "vermilion_electric", optional = true, opensWith = "go_vermilion", kind = "defeat", types = {"electric"},
		species = {"Voltorb", "Magnemite", "Pikachu"}, count = 15, giver = "Teniente Surge, Lider de Gimnasio",
		title = "La Central de Energia",
		text = "De camino a Ciudad Carmin, al sureste de Ciudad Azafran, esta la Central de Energia, llena de Pokemon de tipo Electrico. Derrota 15 (Voltorb, Magnemite, Pikachu...) para ver como luchan los mios. En la planta baja estan los mas flojos; arriba hay Magneton, Electrode y Raichu. (Opcional: si te ves fuerte, ve directamente a Ciudad Carmin.)",
		reward = {exp = 55000, money = 3000},
		map = {{1135, 1110, 7, "Central de Energia (planta baja)"}},
	},
	{
		id = "surge", kind = "badge", badge = "thunderBadge", giver = "Teniente Surge, Lider de Gimnasio",
		title = "La Medalla Trueno",
		text = "Desafia al Teniente Surge en el Gimnasio de Ciudad Carmin, en el piso de arriba (sube las escaleras). Sus Pokemon son Magneton, Electrode, Shiny Electrode y Raichu. Recomendado: nivel 40 y varios Pokemon de tipo Tierra: aunque la electricidad no les hace nada, sus golpes normales duelen.",
		reward = {exp = 0, money = 8000},
		rewardText = "Medalla Trueno, 1 piedra trueno, sin tope de nivel 40 y +5% de dano y defensa a tus Pokemon de tipo Electrico",
		map = {{1020, 1272, 5, "Teniente Surge, Gimnasio de Ciudad Carmin"}},
	},
	-- ===== Ciudad Azulona (Erika) =====
	{
		id = "celadon_counter", kind = "defeat", types = {"flying"},
		species = {"Noctowl", "Hoothoot"}, count = 25, giver = "Profesor Oak",
		title = "Contra las plantas",
		text = "La siguiente Lider, Erika, usa Pokemon de tipo Planta, y los de tipo Volador les hacen mucho dano. Para entender como luchan, derrota 25 Pokemon de tipo Volador: al norte de Ciudad Carmin, de camino a Azulona, hay Noctowl y Hoothoot. Usa un Pokemon de tipo Electrico, que es muy eficaz contra ellos.",
		reward = {exp = 72000, money = 3000, items = {{id = 26659, count = 20}}},
		map = {{1011, 1150, 7, "Noctowl y Hoothoot, al norte de Ciudad Carmin"}},
	},
	{
		id = "go_celadon", kind = "reach", town = "celadon", giver = "Profesor Oak",
		title = "Rumbo a Ciudad Azulona",
		text = "Ve hacia el oeste desde Ciudad Azafran hasta Ciudad Azulona, la ciudad de los grandes almacenes. Alli esta el gimnasio de Erika.",
		reward = {exp = 72000, money = 3000, items = {{id = 27643, count = 20}, {id = 27645, count = 5}}},
	},
	{
		id = "celadon_grass", optional = true, kind = "defeat", types = {"grass"}, species = {"Tangela", "Oddish", "Bellsprout"}, count = 15,
		giver = "Erika, Lider de Gimnasio",
		title = "Entrenamiento de planta",
		text = "Antes de retarme, demuestra que sabes tratar con el tipo Planta: derrota 15 Pokemon de tipo Planta (Tangela, Oddish, Bellsprout...). Pulsa Ver en el mapa para saber donde estan. (Si te ves fuerte, puedes retar a Erika directamente.)",
		reward = {exp = 89000, money = 4000},
	},
	{
		id = "erika", kind = "badge", badge = "rainbowBadge", giver = "Erika, Lider de Gimnasio",
		title = "La Medalla Arcoiris",
		text = "Desafia a Erika en el Gimnasio de Ciudad Azulona. Sus Pokemon son Tangela, Victreebel, Vileplume y Bellossom. Recomendado: nivel 48-50 y un Pokemon de tipo Fuego, Volador, Veneno o Bicho.",
		reward = {exp = 0, money = 12000},
		rewardText = "Medalla Arcoiris, 1 piedra hoja, sin tope de nivel 50 y +5% de dano y defensa a tus Pokemon de tipo Planta",
		map = {{843, 1114, 5, "Erika, Gimnasio de Ciudad Azulona"}},
	},
	-- ===== Ciudad Azafran (Sabrina) =====
	{
		-- dos formas de cumplirla: derrotar 25 fantasmas o capturar un Haunter (orCatch)
		id = "lavender_gastly", kind = "defeat", types = {"ghost"}, species = {"Gastly", "Haunter"}, count = 25,
		orCatch = {"Haunter"}, giver = "Profesor Oak",
		title = "La Torre Pokemon",
		text = "Sabrina, la Lider de Ciudad Azafran, usa Pokemon Psiquicos y es muy fuerte. Los Pokemon de tipo Fantasma y Bicho son los que mejor le plantan cara. Ve a Pueblo Lavanda y elige: derrota 25 Pokemon Fantasma o captura un Haunter, que te servira contra ella. Ojo: los fantasmas de Kanto tambien son de tipo Veneno y los ataques psiquicos les hacen mucho dano. Cuidado con los Gengar!",
		reward = {exp = 160000, money = 4000, items = {{id = 26659, count = 20}}},
	},
	{
		id = "saffron_psychic", optional = true, kind = "defeat", types = {"psychic"}, species = {"Exeggcute", "Slowpoke"}, count = 15,
		giver = "Sabrina, Lider de Gimnasio",
		title = "Entrenamiento psiquico",
		text = "Ya sabia que vendrias. Antes de retarme, derrota 15 Pokemon de tipo Psiquico (Exeggcute, Slowpoke, Abra...). Pulsa Ver en el mapa para saber donde estan. (Si te ves fuerte, puedes retar a Sabrina directamente.)",
		reward = {exp = 192000, money = 5000},
	},
	{
		id = "sabrina", kind = "badge", badge = "marshBadge", giver = "Sabrina, Lider de Gimnasio",
		title = "La Medalla Pantano",
		text = "Desafia a Sabrina en el Gimnasio de Ciudad Azafran. Sus Pokemon son Kadabra, Mr. Mime, Espeon y Alakazam. Recomendado: nivel 58-60 y un Pokemon de tipo Fantasma o Bicho.",
		reward = {exp = 0, money = 15000},
		rewardText = "Medalla Pantano, 1 piedra enigma, sin tope de nivel 60 y +5% de dano y defensa a tus Pokemon de tipo Psiquico",
		map = {{1097, 1048, 7, "Sabrina, Gimnasio de Ciudad Azafran"}},
	},
	-- ===== Ciudad Fucsia (Koga) =====
	{
		-- solo cuentan estas especies derrotadas dentro de area: los alrededores de Fucsia, con la cueva
		id = "fuchsia_counter", kind = "defeat", count = 50, giver = "Profesor Oak",
		species = {"Doduo", "Dodrio", "Tauros", "Scyther", "Scizor", "Hitmonlee", "Hitmonchan", "Hitmontop", "Tyrogue"},
		area = {fromX = 1090, toX = 1340, fromY = 1240, toY = 1500, fromZ = 6, toZ = 8},
		title = "Entrenamiento en el Safari",
		text = "El siguiente Lider, Koga, es un maestro ninja del tipo Veneno. Antes de retarle, entrena en los alrededores de Ciudad Fucsia: derrota 50 Pokemon entre Doduo, Dodrio, Tauros, Scyther, Scizor, Hitmonlee, Hitmonchan, Hitmontop y Tyrogue. Pulsa Ver en el mapa para saber donde estan.",
		reward = {exp = 157000, money = 5000, items = {{id = 26659, count = 25}}},
		map = {{1142, 1313, 7, "Zona Safari: Doduo, Dodrio y Tauros"}, {1130, 1415, 6, "Scyther y Scizor"},
			{1195, 1450, 8, "Cueva: Hitmonlee, Hitmonchan, Hitmontop y Tyrogue"}},
	},
	{
		id = "go_fuchsia", kind = "reach", town = "fuchsia", giver = "Profesor Oak",
		title = "Rumbo a Ciudad Fucsia",
		text = "Ciudad Fucsia esta en el sureste de Kanto, junto a la Zona Safari. El camino es largo: llevate pociones. Pulsa Ver en el mapa para ver donde esta.",
		reward = {exp = 157000, money = 5000, items = {{id = 27643, count = 25}, {id = 27645, count = 8}}},
	},
	{
		id = "fuchsia_poison", optional = true, kind = "defeat", types = {"poison"}, species = {"Koffing", "Grimer", "Ekans", "Venonat"}, count = 15,
		giver = "Koga, Lider de Gimnasio",
		title = "Entrenamiento venenoso",
		text = "Fu fu fu. Antes de retarme, demuestra que resistes el veneno: derrota 15 Pokemon de tipo Veneno (Koffing, Grimer, Ekans...). Pulsa Ver en el mapa para saber donde estan. (Si te ves fuerte, puedes retar a Koga directamente.)",
		reward = {exp = 183000, money = 6000},
	},
	{
		id = "koga", kind = "badge", badge = "soulBadge", giver = "Koga, Lider de Gimnasio",
		title = "La Medalla Alma",
		text = "Desafia a Koga en el Gimnasio de Ciudad Fucsia. Sus Pokemon son Venomoth, Crobat, Muk y Weezing. Recomendado: nivel 68-70 y un Pokemon de tipo Psiquico o Tierra (ojo: Crobat vuela y la Tierra no le afecta).",
		reward = {exp = 0, money = 18000},
		rewardText = "Medalla Alma, 1 piedra veneno, sin tope de nivel 70 y +5% de dano y defensa a tus Pokemon de tipo Veneno",
		map = {{1195, 1376, 7, "Koga, Gimnasio de Ciudad Fucsia"}},
	},
	-- ===== Isla Canela (Blaine) =====
	{
		-- opcional: se abre junto con "Rumbo a Isla Canela". Solo cuentan las derrotas dentro de area
		id = "cinnabar_counter", optional = true, kind = "defeat", count = 50, giver = "Profesor Oak",
		species = {"Rapidash", "Ninetales", "Arcanine", "Magcargo", "Houndoom", "Charizard"},
		area = {fromX = 640, toX = 900, fromY = 1290, toY = 1600, fromZ = 1, toZ = 14},
		title = "Preparacion contra Blaine",
		text = "Blaine, el Lider de Isla Canela, usa Pokemon de Fuego, y a su isla se llega por mar o volando. Si quieres prepararte, derrota en los alrededores de la isla 50 Pokemon de Fuego entre Rapidash, Ninetales, Arcanine, Magcargo, Houndoom y Charizard. Pulsa Ver en el mapa para saber donde estan.",
		reward = {exp = 212000, money = 6000, items = {{id = 26688, count = 25}}},
		map = {{774, 1437, 6, "Rapidash y Houndoom", "Rapidash"},
			{811, 1440, 4, "Arcanine y Ninetales", "Arcanine"},
			{844, 1556, 6, "Charizard, Arcanine y Ninetales", "Charizard"}},
	},
	{
		id = "go_cinnabar", kind = "reach", town = "cinnabar", giver = "Profesor Oak",
		title = "Rumbo a Isla Canela",
		text = "Puedes ir volando con un Pokemon que sepa volar, o surfeando: saca un Pokemon que sepa surfear, camina hacia el agua y navega desde Pueblo Paleta hacia el sur hasta Isla Canela.",
		reward = {exp = 212000, money = 6000, items = {{id = 27641, count = 25}, {id = 27645, count = 10}}},
	},
	{
		-- desactivada: sobraba con "Preparacion contra Blaine" (se deja para no mover los indices)
		id = "cinnabar_fire", disabled = true, optional = true, kind = "defeat", types = {"fire"}, species = {"Growlithe", "Vulpix", "Ponyta"}, count = 15,
		giver = "Blaine, Lider de Gimnasio",
		title = "Entrenamiento de fuego",
		text = "Ja! Antes de retarme, a ver si aguantas el calor: derrota 15 Pokemon de tipo Fuego en Isla Canela (Growlithe, Vulpix, Ponyta...). Pulsa Ver en el mapa para saber donde estan. (Si te ves fuerte, puedes retar a Blaine directamente.)",
		reward = {exp = 243000, money = 7000},
	},
	{
		id = "blaine", kind = "badge", badge = "volcanoBadge", giver = "Blaine, Lider de Gimnasio",
		title = "La Medalla Volcan",
		text = "Desafia a Blaine en el Gimnasio de Isla Canela. Sus Pokemon son Shiny Ninetales, Magmar, Shiny Rapidash y Arcanine. Recomendado: nivel 78-80 y un Pokemon de tipo Agua, Tierra o Roca.",
		reward = {exp = 0, money = 22000},
		rewardText = "Medalla Volcan, 1 piedra fuego, sin tope de nivel 80 y +5% de dano y defensa a tus Pokemon de tipo Fuego",
		map = {{790, 1371, 4, "Blaine, Gimnasio de Isla Canela"}},
	},
	-- ===== Ciudad Verde (Giovanni) =====
	{
		-- entrenamiento para subir de nivel (el id se conserva: las partidas guardan el indice)
		id = "viridian_ground", optional = true, kind = "defeat", count = 50, giver = "Profesor Oak",
		species = {"Electabuzz", "Electrode", "Magneton", "Venusaur", "Vileplume", "Victreebel"},
		title = "El ultimo gimnasio",
		text = "El gimnasio de Ciudad Verde por fin ha abierto: Giovanni usa Pokemon de Tierra, debiles contra Agua, Planta y Hielo. Para entrenar, derrota 50 Pokemon entre Electabuzz, Electrode y Magneton, o en la gran zona de Venusaur, Vileplume y Victreebel, un poco al norte. Ojo: no uses electricos contra Giovanni. Pulsa Ver en el mapa.",
		reward = {exp = 862000, money = 8000},
		map = {{838, 1214, 4, "Venusaur, Vileplume y Victreebel", "Venusaur"},
			{890, 1216, 4, "Venusaur, Vileplume y Victreebel", "Victreebel"},
			{848, 1312, 7, "Electabuzz, Electrode y Magneton", "Electabuzz"}},
	},
	{
		id = "giovanni", kind = "badge", badge = "earthBadge", giver = "Giovanni, Lider de Gimnasio",
		title = "La Medalla Tierra",
		text = "Desafia a Giovanni en el Gimnasio de Ciudad Verde. Sus Pokemon son Shiny Dugtrio, Shiny Persian, Nidoqueen, Golem, Nidoking y Shiny Rhydon. Recomendado: nivel 88-90 y un Pokemon de tipo Agua, Planta o Hielo.",
		reward = {exp = 0, money = 30000},
		rewardText = "Medalla Tierra, 1 piedra tierra, las 8 medallas de Kanto, sin tope de nivel y +5% de dano y defensa a tus Pokemon de tipo Tierra",
		map = {{743, 1074, 6, "Giovanni, Gimnasio de Ciudad Verde"}},
	},
	-- ===== Liga Pokemon (quest indigoLeague: Alto Mando + campeon) =====
	{
		id = "victory_road", kind = "defeat", species = {"Graveler", "Machoke", "Golbat", "Onix", "Rhyhorn", "Arbok"}, count = 25,
		giver = "Profesor Oak",
		title = "La Calle Victoria",
		text = "Tienes las 8 medallas! Al oeste de Ciudad Verde, Simon el guardia te dejara pasar a la Calle Victoria (nivel 90). Lleva una cuerda, un Pokemon que sepa surfear, otro de tipo Roca o Lucha que rompa rocas y otro de tipo Planta que corte los arbustos del final. Derrota 25 de sus Pokemon (Graveler, Machoke, Golbat, Onix, Rhyhorn, Arbok) y llega a nivel 100: lo piden en la Liga.",
		reward = {exp = 1082000, money = 10000, items = {{id = 27647, count = 30}, {id = 27645, count = 15}}},
		map = {{538, 1094, 7, "Simon, entrada de la Calle Victoria"}, {478, 1087, 8, "Calle Victoria (subterraneo -1)"}, {430, 1117, 9, "Calle Victoria (subterraneo -2)"}},
	},
	{
		id = "league", kind = "badge", badge = "indigoLeague", giver = "Profesor Oak",
		title = "La Liga Pokemon",
		text = "Habla con el portero de la Meseta Anil y desafia al Alto Mando: Lorelei (Hielo), Bruno (Lucha), Agatha (Fantasma), Lance (Dragon) y, por ultimo, el campeon. Solo tendras 25 pociones y 5 revivir para todos los combates.",
		reward = {exp = 0, money = 50000},
		rewardText = "Trofeo de la Liga Indigo, 500.000 de gold y tu nombre en el Salon de la Fama",
		map = {{260, 1074, 7, "Portero de la Liga Pokemon"}},
	},
	-- ===== Capitulo 2: Johto. Se abre sola al ganar la Liga (y al entrar, a quien ya la tenia) =====
	{
		id = "oak_league", kind = "talk", npc = "Professor Oak", giver = "Profesor Oak",
		title = "Vuelve con el Profesor Oak",
		text = "Eres el Campeon de la Liga. El Profesor Oak quiere verte en su laboratorio de Pueblo Paleta. Ve a hablar con el (di hola).",
		reward = {items = {{id = 26688, count = 50}}},
		map = {{720, 1193, 7, "Profesor Oak"}},
	},
	{
		id = "elm_meet", kind = "talk", npc = "Professor Elm", giver = "Profesor Oak",
		title = "El Profesor Elm",
		text = "Elm, un amigo de Oak, investiga en Pueblo Primavera, en Johto. Habla con Oak (di hola y despues johto) para que te mande alli, y busca a Elm en su laboratorio, al oeste del Centro Pokemon.",
		reward = {exp = 100000, money = 100000},
		map = {{720, 1193, 7, "Profesor Oak"}, {3208, 1294, 7, "Profesor Elm"}},
	},
	-- ===== Cartas: se abre al conocer a Julie, junto con "Primeras capturas" =====
	{
		-- se cumple al terminar un duelo de practica, se gane o se pierda (progressionOnPracticeDuel)
		id = "first_duel", optional = true, opensWith = "julie_rattata", kind = "duel", giver = "Profesor Oak",
		title = "Tu primer duelo de cartas",
		text = "Cada especie de Kanto que captures por primera vez te da su carta. Para aprender a jugar no te hace falta ninguna: abre el archivador (icono de cartas de arriba), entra en Barajas y pulsa Practicar. Te prestamos la baraja.",
		reward = {exp = 500, packs = 1},
	},
	-- ===== Guaridas: se abre al ganar la Liga, junto con "Vuelve con el Profesor Oak" =====
	{
		id = "den_first", optional = true, opensWith = "oak_league", kind = "defeat", count = 30, giver = "Profesor Oak",
		area = {fromX = 5000, toX = 9480, fromY = 5000, toY = 5924, fromZ = 10, toZ = 10}, -- GUARIDA_AREA (guaridas.lua)
		title = "Las guaridas",
		text = "Como Campeon ya puedes entrar en las guaridas de los Pokemon mas fuertes. Abre el mapa (Ctrl+Tab): la cara de cada Pokemon marca donde esta la suya. Entra en cualquiera y derrota 30 Pokemon dentro.",
		reward = {money = 50000, items = {{id = 26688, count = 50}}},
	},
	-- ===== Johto, primera parte: las escuchas de Elm y el gimnasio de Ciudad Malva. Van al final por los indices =====
	{
		id = "elm_noise", kind = "defeat", species = {"Magneton", "Magnemite", "Luxio"}, count = 40, giver = "Profesor Elm",
		title = "Demasiado ruido",
		text = "Elm ha repartido aparatos por Johto para escuchar de noche a los Pokemon, pero el de Pueblo Primavera solo capta zumbidos. Vienen de las cuatro islas electricas que hay en el mar, al noroeste del pueblo. Ve surfeando o volando y derrota 40 entre Magneton, Magnemite y Luxio para que vuelva el silencio.",
		reward = {exp = 700000, money = 40000, items = {{id = 26688, count = 30}}},
		map = {{3112, 1197, 7, "Islas electricas, al noroeste de Pueblo Primavera", "Magneton"}},
	},
	{
		id = "go_cherrygrove", kind = "reach", town = "cherrygrove", giver = "Profesor Elm",
		title = "Rumbo a Ciudad Cerezo",
		text = "Ya se oye algo! La senal mas clara llega del segundo aparato, en Ciudad Cerezo. Sigue el camino hacia el oeste desde Pueblo Primavera hasta llegar alli.",
		reward = {exp = 350000, money = 20000, items = {{id = 27641, count = 25}, {id = 27645, count = 10}}},
	},
	{
		id = "elm_voice", kind = "catch", species = {"Hoothoot"}, count = 1, giver = "Profesor Elm",
		title = "La voz de la noche",
		text = "El aparato de Ciudad Cerezo ha grabado un canto que se repite todas las noches a la misma hora. Elm cree que es de un Hoothoot y quiere compararlo. Captura uno en el camino entre Pueblo Primavera y Ciudad Cerezo.",
		reward = {exp = 350000, money = 20000, items = {{id = 26688, count = 30}}},
	},
	{
		id = "go_violet", kind = "reach", town = "violet", giver = "Profesor Elm",
		title = "Rumbo a Ciudad Malva",
		text = "No era solo un canto: las aves de todo Johto contestan a la vez, mirando hacia Ciudad Malva. Quien mas sabe de aves alli es Falkner, el Lider de Gimnasio. Ve hacia el noroeste desde Ciudad Cerezo y preguntale.",
		reward = {exp = 400000, money = 25000, items = {{id = 27641, count = 25}, {id = 27645, count = 10}}},
	},
	{
		id = "violet_electric", optional = true, kind = "catch", types = {"electric"}, species = {"Electabuzz", "Manectric", "Electrike", "Flaaffy"}, count = 1,
		giver = "Falkner, Lider de Gimnasio",
		title = "Un rayo contra el viento",
		text = "Mis aves no temen a casi nadie, pero respetan al rayo. Si quieres llegar preparado, captura un Pokemon de tipo Electrico al norte de Ciudad Malva: hay muchos Electabuzz y Manectric. (Si te ves fuerte, puedes retar a Falkner directamente.)",
		reward = {exp = 500000, money = 25000},
	},
	{
		id = "falkner", kind = "badge", badge = "zephyrBadge", giver = "Falkner, Lider de Gimnasio",
		title = "La Medalla Cefiro",
		text = "Falkner solo contara lo que sabe a quien le venza. Desafiale en el Gimnasio de Ciudad Malva, al este de la ciudad. Sus Pokemon son Noctowl, Xatu, Fearow, Skarmory y Shiny Pidgeot. Recomendado: nivel 120 y Pokemon de tipo Electrico, Roca o Hielo.",
		reward = {exp = 0, money = 60000},
		rewardText = "Medalla Cefiro, 1 sobre de cartas, 1 piedra pluma y +5% de dano y defensa a tus Pokemon de tipo Volador",
		map = {{2855, 1162, 7, "Falkner, Gimnasio de Ciudad Malva"}},
	},
	-- ===== Johto, segunda parte: el canto recorre la region (de Azalea a Endrino) =====
	{
		id = "go_azalea", kind = "reach", town = "azalea", giver = "Profesor Elm",
		title = "Rumbo a Pueblo Azalea",
		text = "Falkner tenia razon: las aves miran al sur. El aparato de Pueblo Azalea esta justo en esa direccion. Ve al suroeste desde Ciudad Malva hasta llegar alli.",
		reward = {exp = 360000, money = 20000, items = {{id = 27641, count = 25}, {id = 27645, count = 10}}},
	},
	{
		id = "azalea_choir", kind = "defeat", species = {"Kricketune"}, count = 25, giver = "Profesor Elm",
		title = "El coro que no duerme",
		text = "Los Kricketune del bosque repiten el mismo canto todas las noches, sin parar, y estan agotados. Derrota 25 al sur de Pueblo Azalea para que descansen y Elm pueda oir el sonido original.",
		reward = {exp = 730000, money = 40000, items = {{id = 26688, count = 30}}},
		map = {{2582, 1493, 7, "Bosque al sur de Pueblo Azalea", "Kricketune"}},
	},
	{
		id = "bugsy", kind = "badge", badge = "hiveBadge", giver = "Bugsy, Lider de Gimnasio",
		title = "La Medalla Colmena",
		text = "Desafia a Bugsy en el Gimnasio de Pueblo Azalea, al norte del pueblo. Sus Pokemon son Ariados, Yanmega, Pinsir, Heracross y Shiny Scizor. Recomendado: nivel 125 y Pokemon de tipo Fuego, Volador o Roca.",
		reward = {exp = 0, money = 65000},
		rewardText = "Medalla Colmena, 1 sobre de cartas, 1 piedra capullo y +5% de dano y defensa a tus Pokemon de tipo Bicho",
		map = {{2597, 1400, 7, "Bugsy, Gimnasio de Pueblo Azalea"}},
	},
	{
		id = "go_goldenrod", kind = "reach", town = "goldenrod", giver = "Profesor Elm",
		title = "Rumbo a Ciudad Trigal",
		text = "Los insectos de Bugsy oyen llegar el canto desde el norte. Ve a Ciudad Trigal, al noroeste de Pueblo Azalea, y busca el siguiente aparato de Elm.",
		reward = {exp = 390000, money = 22500, items = {{id = 27641, count = 25}, {id = 27645, count = 10}}},
	},
	{
		id = "golden_thieves", kind = "defeat", species = {"Linoone"}, count = 45, giver = "Profesor Elm",
		title = "Ladrones de cables",
		text = "El aparato de Ciudad Trigal esta mudo: los Linoone se han llevado los cables para forrar sus madrigueras. Derrota 45 en los campos del sureste para recuperarlos todos.",
		reward = {exp = 790000, money = 45000, items = {{id = 26688, count = 30}}},
		map = {{2516, 1292, 7, "Campos al sureste de Ciudad Trigal", "Linoone"}},
	},
	{
		id = "whitney", kind = "badge", badge = "plainBadge", giver = "Whitney, Lider de Gimnasio",
		title = "La Medalla Llanura",
		text = "Desafia a Whitney en el Gimnasio de Ciudad Trigal, en la plaza grande, al sureste del Centro Pokemon. Sus Pokemon son Girafarig, Wigglytuff, Granbull, Ursaring y Shiny Miltank. Recomendado: nivel 130 y Pokemon de tipo Lucha, Acero o Veneno.",
		reward = {exp = 0, money = 70000},
		rewardText = "Medalla Llanura, 1 sobre de cartas, 1 piedra corazon y +5% de dano y defensa a tus Pokemon de tipo Normal",
		map = {{2483, 1230, 7, "Whitney, Gimnasio de Ciudad Trigal"}},
	},
	{
		id = "go_ecruteak", kind = "reach", town = "ecruteak", giver = "Profesor Elm",
		title = "Rumbo a Ciudad Iris",
		text = "Con el aparato arreglado, el canto se oye claro, y viene de Ciudad Iris. Ve hacia el noreste desde Ciudad Trigal hasta llegar alli.",
		reward = {exp = 430000, money = 25000, items = {{id = 27641, count = 25}, {id = 27645, count = 10}}},
	},
	{
		id = "ecru_walkers", kind = "defeat", species = {"Cacturne"}, count = 35, giver = "Profesor Elm",
		title = "Sombras que caminan",
		text = "Cuando suena el canto, los Cacturne del sur echan a andar en fila hacia el mar y asustan a los viajeros. Derrota 35 para despejar el camino.",
		reward = {exp = 850000, money = 50000, items = {{id = 26688, count = 30}}},
		map = {{2742, 1091, 7, "Campo al sur de Ciudad Iris", "Cacturne"}},
	},
	{
		id = "morty", kind = "badge", badge = "fogBadge", giver = "Morty, Lider de Gimnasio",
		title = "La Medalla Niebla",
		text = "Desafia a Morty en el Gimnasio de Ciudad Iris, al noroeste de la ciudad. Sus Pokemon son Dusclops, Banette, Mismagius, Drifblim y Shiny Gengar. Recomendado: nivel 135 y Pokemon de tipo Fantasma o Siniestro.",
		reward = {exp = 0, money = 75000},
		rewardText = "Medalla Niebla, 1 sobre de cartas, 1 piedra oscuridad y +5% de dano y defensa a tus Pokemon de tipo Fantasma",
		map = {{2715, 989, 7, "Morty, Gimnasio de Ciudad Iris"}},
	},
	{
		id = "go_cianwood", kind = "reach", town = "cianwood", giver = "Profesor Elm",
		title = "Rumbo a Ciudad Orquidea",
		text = "Morty dice que algo contesta al canto desde el mar. Ciudad Orquidea esta en una isla al oeste de Johto: tendras que llegar surfeando o volando.",
		reward = {exp = 460000, money = 27500, items = {{id = 27641, count = 25}, {id = 27645, count = 10}}},
	},
	{
		id = "cian_bells", kind = "defeat", species = {"Bronzong", "Claydol"}, count = 50, giver = "Profesor Elm",
		title = "Las campanas de la isla",
		text = "Quien contesta son los Bronzong y los Claydol de la isla de las palmeras: repican todos a la vez, tan fuerte que levantan las olas. Ve surfeando o volando al norte de Ciudad Orquidea y derrota 50.",
		reward = {exp = 920000, money = 55000, items = {{id = 26688, count = 30}}},
		map = {{2162, 1131, 7, "Isla de las palmeras, al norte de Ciudad Orquidea", "Bronzong"}},
	},
	{
		id = "chuck", kind = "badge", badge = "stormBadge", giver = "Chuck, Lider de Gimnasio",
		title = "La Medalla Tormenta",
		text = "Desafia a Chuck en el Gimnasio de Ciudad Orquidea, al noroeste de la ciudad. Sus Pokemon son Primeape, Breloom, Hariyama, Machamp y Shiny Poliwrath. Recomendado: nivel 140 y Pokemon de tipo Volador, Psiquico o Hada.",
		reward = {exp = 0, money = 80000},
		rewardText = "Medalla Tormenta, 1 sobre de cartas, 1 piedra puno y +5% de dano y defensa a tus Pokemon de tipo Lucha",
		map = {{2170, 1180, 7, "Chuck, Gimnasio de Ciudad Orquidea"}},
	},
	{
		id = "go_olivine", kind = "reach", town = "olivine", giver = "Profesor Elm",
		title = "Rumbo a Ciudad Olivo",
		text = "Chuck cree que Jasmine puede averiguar de donde sale el canto. Vuelve a tierra firme: Ciudad Olivo esta al noreste de Ciudad Orquidea.",
		reward = {exp = 490000, money = 30000, items = {{id = 27641, count = 25}, {id = 27645, count = 10}}},
	},
	{
		id = "oliv_silence", kind = "defeat", species = {"Exploud"}, count = 30, giver = "Profesor Elm",
		title = "Un minuto de silencio",
		text = "Jasmine necesita silencio para escuchar a su acero, y los Exploud de la isla del oeste no paran de gritar. Ve surfeando o volando y derrota 30.",
		reward = {exp = 990000, money = 60000, items = {{id = 26688, count = 30}}},
		map = {{2259, 1106, 7, "Isla al oeste de Ciudad Olivo", "Exploud"}},
	},
	{
		id = "jasmine", kind = "badge", badge = "mineralBadge", giver = "Jasmine, Lider de Gimnasio",
		title = "La Medalla Mineral",
		text = "Desafia a Jasmine en el Gimnasio de Ciudad Olivo, al oeste de la ciudad. Sus Pokemon son Magnezone, Bastiodon, Aggron, Metagross y Shiny Steelix. Recomendado: nivel 145 y Pokemon de tipo Tierra, Fuego o Lucha.",
		reward = {exp = 0, money = 85000},
		rewardText = "Medalla Mineral, 1 sobre de cartas, 1 piedra roca y +5% de dano y defensa a tus Pokemon de tipo Acero",
		map = {{2318, 1125, 7, "Jasmine, Gimnasio de Ciudad Olivo"}},
	},
	{
		id = "go_mahogany", kind = "reach", town = "mahogany", giver = "Profesor Elm",
		title = "Rumbo a Pueblo Caoba",
		text = "El acero de Jasmine apunta al este, hacia el frio. Cruza Johto pasando por Ciudad Iris hasta llegar a Pueblo Caoba.",
		reward = {exp = 530000, money = 32500, items = {{id = 27641, count = 25}, {id = 27645, count = 10}}},
	},
	{
		id = "maho_drift", kind = "defeat", species = {"Drifblim"}, count = 45, giver = "Profesor Elm",
		title = "Contra el viento",
		text = "Los Drifblim que rodean Pueblo Caoba flotan contra el viento, todos hacia las montanas, y tapan la senal. Derrota 45 al oeste del pueblo.",
		reward = {exp = 1060000, money = 65000, items = {{id = 26688, count = 30}}},
		map = {{2873, 1002, 7, "Bosque al oeste de Pueblo Caoba", "Drifblim"}},
	},
	{
		id = "pryce", kind = "badge", badge = "glacierBadge", giver = "Pryce, Lider de Gimnasio",
		title = "La Medalla Glaciar",
		text = "Desafia a Pryce en el Gimnasio de Pueblo Caoba, al noroeste del pueblo. Sus Pokemon son Dewgong, Cloyster, Weavile, Mamoswine y Shiny Lapras. Recomendado: nivel 150 y Pokemon de tipo Lucha, Electrico o Planta.",
		reward = {exp = 0, money = 90000},
		rewardText = "Medalla Glaciar, 1 sobre de cartas, 1 piedra hielo y +5% de dano y defensa a tus Pokemon de tipo Hielo",
		map = {{2921, 996, 7, "Pryce, Gimnasio de Pueblo Caoba"}},
	},
	{
		id = "go_blackthorn", kind = "reach", town = "blackthorn", giver = "Profesor Elm",
		title = "Rumbo a Ciudad Endrino",
		text = "Pryce lo recuerda: el canto lo empiezan los dragones de Ciudad Endrino. Sigue hacia el este desde Pueblo Caoba, entre las montanas.",
		reward = {exp = 570000, money = 35000, items = {{id = 27641, count = 25}, {id = 27645, count = 10}}},
	},
	{
		id = "black_pass", kind = "defeat", species = {"Aggron", "Rampardos", "Rhydon"}, count = 50, giver = "Profesor Elm",
		title = "El paso de piedra",
		text = "El canto resuena en la roca y tiene furiosos a los Pokemon de la montana. Derrota 50 entre Aggron, Rampardos y Rhydon para que el paso vuelva a ser seguro.",
		reward = {exp = 1150000, money = 70000, items = {{id = 26688, count = 30}}},
		map = {{3107, 992, 7, "Montanas al suroeste de Ciudad Endrino", "Aggron"}},
	},
	{
		id = "clair", kind = "badge", badge = "risingBadge", giver = "Clair, Lider de Gimnasio",
		title = "La Medalla Dragon",
		text = "Desafia a Clair en el Gimnasio de Ciudad Endrino, en lo alto de la escalera roja, al oeste de la ciudad. Sus Pokemon son Altaria, Flygon, Salamence, Dragonite y Shiny Kingdra. Recomendado: nivel 156 y Pokemon de tipo Hielo, Hada o Dragon.",
		reward = {exp = 0, money = 95000},
		rewardText = "Medalla Dragon, 1 sobre de cartas, 1 piedra dragon y +5% de dano y defensa a tus Pokemon de tipo Dragon",
		map = {{3109, 921, 7, "Clair, Gimnasio de Ciudad Endrino"}},
	},
	{
		id = "johto_league", kind = "badge", badge = "johtoLeague", giver = "Profesor Elm",
		title = "El ultimo canto",
		text = "El canto era una llamada, y es para ti. En la montana de Ciudad Endrino, junto a la escalera del gimnasio, se ha abierto la puerta de la Liga de Johto. Habla con el guardia y vence seguidos a Will (Psiquico), Koga (Veneno), Bruno (Lucha), Karen (Siniestro) y al campeon, Lance (Dragon). Tendras 25 pociones y 5 revivir para todos. Recomendado: nivel 160.",
		reward = {exp = 0, money = 100000},
		rewardText = "800.000 de gold, 3 piedras dragon, el premio semanal y tu nombre como Campeon de Johto",
		map = {{3130, 925, 7, "Puerta de la Liga de Johto"}},
	},
	-- ===== Las Hondas (lib/core/hondas.lua): despues de la mision de las guaridas. opensAfter = se abre al acabar esa =====
	{
		id = "hondas_enter", optional = true, opensAfter = "den_first", kind = "explore", place = "hondas", count = 1, giver = "Telmo, guia de las Hondas",
		title = "La grieta",
		text = "Un guia llamado Telmo ha encontrado una grieta en la Calle Victoria, cerca de la salida a la Liga. Baja a las Hondas, unas cuevas que nadie pisa desde hace anos. Habla con el y baja. Hace falta nivel 120.",
		reward = {exp = 500000, money = 40000, items = {{id = 27641, count = 25}, {id = 27645, count = 10}}},
		map = {{323, 1094, 9, "Grieta de las Hondas, en la Calle Victoria"}},
	},
	{
		id = "hondas_blue", optional = true, opensAfter = "hondas_enter", kind = "defeat", species = {"Sealeo", "Charmeleon", "Growlithe"}, count = 80, giver = "Telmo, guia de las Hondas",
		area = {fromX = 0, toX = 716, fromY = 288, toY = 1081, fromZ = 10, toZ = 14},
		title = "Hielo y brasas",
		text = "Alrededor del refugio azul, el hielo y el fuego se disputan las galerias. Derrota 80 entre Sealeo, Charmeleon y Growlithe en las Hondas para que Telmo pueda trazar un camino seguro.",
		reward = {exp = 900000, money = 60000, items = {{id = 26688, count = 30}}},
		map = {{247, 856, 12, "Refugio azul de las Hondas", "Sealeo"}},
	},
	{
		id = "hondas_green", optional = true, opensAfter = "hondas_blue", kind = "defeat", species = {"Venusaur", "Victreebel", "Hypno"}, count = 80, giver = "Telmo, guia de las Hondas",
		area = {fromX = 0, toX = 716, fromY = 288, toY = 1081, fromZ = 10, toZ = 14},
		title = "El jardin sin sol",
		text = "En el refugio verde crecen plantas enormes sin una gota de sol. Telmo quiere saber de que se alimentan. Derrota 80 entre Venusaur, Victreebel e Hypno en las Hondas.",
		reward = {exp = 1000000, money = 65000, items = {{id = 26688, count = 30}}},
		map = {{235, 476, 12, "Refugio verde de las Hondas", "Venusaur"}},
	},
	{
		id = "hondas_gold", optional = true, opensAfter = "hondas_green", kind = "defeat", species = {"Hariyama", "Hitmonchan", "Gengar"}, count = 80, giver = "Telmo, guia de las Hondas",
		area = {fromX = 0, toX = 716, fromY = 288, toY = 1081, fromZ = 10, toZ = 14},
		title = "Golpes en la oscuridad",
		text = "Desde el refugio dorado se oyen golpes toda la noche: son los luchadores, que entrenan contra las sombras. Derrota 80 entre Hariyama, Hitmonchan y Gengar en las Hondas.",
		reward = {exp = 1100000, money = 70000, items = {{id = 26688, count = 30}}},
		map = {{592, 696, 12, "Refugio dorado de las Hondas", "Hariyama"}},
	},
	{
		id = "hondas_chests", optional = true, opensAfter = "hondas_enter", kind = "chests", count = 14, giver = "Telmo, guia de las Hondas",
		title = "Los catorce cofres",
		text = "Quien excavo las Hondas dejo catorce cofres escondidos. Encuentralos y abrelos todos. Telmo, en cada refugio, te dice hacia donde esta el mas cercano que te falta.",
		reward = {exp = 1500000, money = 250000, packs = 5},
		map = {{247, 856, 12, "Refugio azul de las Hondas"}, {235, 476, 12, "Refugio verde de las Hondas"}, {592, 696, 12, "Refugio dorado de las Hondas"}},
	},
	-- ===== Veta Vieja (lib/core/veta.lua): el pueblo minero de debajo del mar, al norte de Ciudad Fucsia =====
	{
		id = "veta_enter", optional = true, opensAfter = "go_fuchsia", kind = "explore", place = "veta", count = 1, giver = "Nilo, el ultimo minero",
		title = "La boca de la mina",
		text = "Al norte de Ciudad Fucsia, al final del camino de tierra, hay una mina cerrada desde hace anos. Baja por ella, sigue las vias hacia el norte y el este y encuentra Veta Vieja, el pueblo de los mineros.",
		reward = {exp = 120000, money = 5000, items = {{id = 27643, count = 20}}},
		map = {{1199, 1268, 7, "Boca de la mina"}, {1219, 1243, 8, "Veta Vieja"}},
	},
	{
		id = "veta_echo", optional = true, opensAfter = "veta_enter", kind = "defeat", species = {"Whismur", "Loudred", "Exploud"}, count = 30, giver = "Nilo, el ultimo minero",
		area = {fromX = 1124, toX = 1308, fromY = 1169, toY = 1310, fromZ = 8, toZ = 9},
		title = "El eco de la mina",
		text = "Los mineros se fueron porque el tunel les repetia la voz, cada vez mas fuerte. Nilo cree que el eco tiene orejas. Derrota 30 entre Whismur, Loudred y Exploud en los tuneles de Veta Vieja.",
		reward = {exp = 160000, money = 6000, items = {{id = 26659, count = 20}}},
		map = {{1150, 1216, 8, "Tuneles de Veta Vieja", "Loudred"}},
	},
	{
		id = "veta_ghosts", optional = true, opensAfter = "veta_echo", kind = "defeat", species = {"Shuppet", "Banette", "Haunter", "Duskull", "Dusclops"}, count = 30, giver = "Nilo, el ultimo minero",
		area = {fromX = 1124, toX = 1308, fromY = 1169, toY = 1310, fromZ = 8, toZ = 9},
		title = "Los que se quedaron",
		text = "Cuando se fue la gente, llegaron otros vecinos. Estan por toda la mina y sobre todo en la galeria de abajo, por la escalera del tunel del sur. Derrota 30 entre Shuppet, Banette, Haunter, Duskull y Dusclops en Veta Vieja.",
		reward = {exp = 180000, money = 7000, items = {{id = 26688, count = 20}}},
		map = {{1203, 1271, 8, "Escalera a la galeria de abajo", "Banette"}},
	},
	-- ===== Vecinos (lib/core/vecinos.lua): un encargo en cada ciudad fuera de la historia. Se abren al hablar con ellos =====
	{
		id = "neighbour_eirian", optional = true, opensAfter = "neighbour_talk", kind = "defeat", species = {"Wingull", "Pelipper"}, count = 30, giver = "Nela, la del quiosco",
		area = {fromX = 134, toX = 474, fromY = 1138, toY = 1478, fromZ = 5, toZ = 7},
		title = "Ladrones de bocadillos",
		text = "Nela abre su quiosco junto a las fuentes de Eirian y los Wingull se lo vacian antes de mediodia. Derrota 30 entre Wingull y Pelipper en la costa de la isla.",
		reward = {exp = 150000, money = 8000, items = {{id = 27643, count = 20}}},
		map = {{277, 1351, 7, nil, "Wingull"}},
		onComplete = function(player) progressionOnNeighbour(player) end,
	},
	{
		id = "neighbour_natturu", optional = true, opensAfter = "neighbour_talk", kind = "catch", species = {"Beautifly", "Dustox"}, count = 2, giver = "Aurora, pintora",
		title = "Alas para un cuadro",
		text = "Aurora pinta lo que ve, pero las mariposas de Natturu no posan. Captura 2 entre Beautifly y Dustox al este de la ciudad para que pueda dibujar sus alas con calma.",
		reward = {exp = 150000, money = 8000, items = {{id = 26659, count = 25}}},
		map = {{758, 1963, 7, nil, "Beautifly"}},
		onComplete = function(player) progressionOnNeighbour(player) end,
	},
	{
		id = "neighbour_snow", optional = true, opensAfter = "neighbour_talk", kind = "defeat", species = {"Delibird"}, count = 10, giver = "Yago, el cartero",
		area = {fromX = 1260, toX = 1600, fromY = 1432, toY = 1772, fromZ = 5, toZ = 8},
		title = "Paquetes sin remite",
		text = "En la isla de la nieve los Delibird se llevan los paquetes del correo y reparten otros que nadie ha pedido. Derrota 10 Delibird para que Yago recupere su saca.",
		reward = {exp = 200000, money = 10000, items = {{id = 27643, count = 25}}},
		map = {{1437, 1666, 7, nil, "Delibird"}},
		onComplete = function(player) progressionOnNeighbour(player) end,
	},
	{
		id = "neighbour_lunna", optional = true, opensAfter = "neighbour_talk", kind = "defeat", species = {"Skarmory"}, count = 20, giver = "Fermin, tejador",
		area = {fromX = 207, toX = 547, fromY = 1494, toY = 1834, fromZ = 7, toZ = 10},
		title = "Nidos de clavos",
		text = "Cada noche desaparecen clavos de los tejados de Lunna. Fermin ha seguido el rastro hasta la cripta del norte, donde los Skarmory hacen sus nidos. Derrota 20 Skarmory.",
		reward = {exp = 450000, money = 25000, items = {{id = 26688, count = 25}}},
		map = {{382, 1612, 7, nil, "Skarmory"}},
		onComplete = function(player) progressionOnNeighbour(player) end,
	},
	{
		id = "neighbour_eternia", optional = true, opensAfter = "neighbour_talk", kind = "defeat", species = {"Fearow"}, count = 20, giver = "Anselmo, apicultor",
		area = {fromX = 207, toX = 547, fromY = 756, toY = 1096, fromZ = 6, toZ = 7},
		title = "Miel para todos",
		text = "Las abejas de Anselmo ya no salen de la colmena: en cuanto asoman, los Fearow se las comen. Sin abejas no hay miel en Eternia. Derrota 20 Fearow en los campos del sur.",
		reward = {exp = 300000, money = 15000, items = {{id = 26688, count = 15}}},
		map = {{421, 1029, 7, nil, "Fearow"}},
		onComplete = function(player) progressionOnNeighbour(player) end,
	},
	{
		id = "neighbour_nostrus", optional = true, opensAfter = "neighbour_talk", kind = "defeat", species = {"Slowpoke", "Slowbro"}, count = 30, giver = "Ramiro, electricista",
		area = {fromX = 1688, toX = 2028, fromY = 1984, toY = 2324, fromZ = 7, toZ = 7},
		title = "El apagon",
		text = "La luz de Nostrus llega por un cable que cruza el mar. Es calido y blando, y los Slowpoke han decidido que es el mejor sitio para dormir. Derrota 30 entre Slowpoke y Slowbro en la costa del sur.",
		reward = {exp = 350000, money = 20000, items = {{id = 26688, count = 20}}},
		map = {{1857, 2209, 7, nil, "Slowpoke"}},
		onComplete = function(player) progressionOnNeighbour(player) end,
	},
	{
		id = "neighbour_arcania", optional = true, opensAfter = "neighbour_talk", kind = "defeat", species = {"Lotad", "Lombre"}, count = 25, giver = "Irene, farolera",
		area = {fromX = 1322, toX = 1662, fromY = 776, toY = 1116, fromZ = 6, toZ = 7},
		title = "Quien apaga las farolas",
		text = "Irene enciende las farolas de Arcania al anochecer y alguien las apaga detras de ella. Por la manana solo encuentra charcos. Derrota 25 entre Lotad y Lombre en el bosque del oeste.",
		reward = {exp = 350000, money = 20000, items = {{id = 26688, count = 20}}},
		map = {{1426, 933, 7, nil, "Lombre"}},
		onComplete = function(player) progressionOnNeighbour(player) end,
	},
	{
		id = "neighbours_all", optional = true, opensAfter = "neighbour_talk", kind = "explore", place = "neighbours", count = 7, giver = "Profesor Oak",
		title = "Siete buenos vecinos",
		text = "Hay siete ciudades que no salen en ningun folleto, y en todas alguien necesita una mano. Ayuda a los vecinos de Eirian, Natturu, Snow, Lunna, Eternia, Nostrus y Arcania. Los encontraras en sus Centros Pokemon.",
		reward = {exp = 800000, money = 100000, packs = 5},
		map = {{308, 1307, 7, "Nela, la del quiosco"}, {701, 2009, 7, "Aurora, pintora"}, {1433, 1602, 6, "Yago, el cartero"}, {381, 1661, 7, "Fermin, tejador"}, {379, 922, 7, "Anselmo, apicultor"}, {1859, 2156, 7, "Ramiro, electricista"}, {1496, 946, 7, "Irene, farolera"}},
	},
	-- ===== Vecinos de Johto (lib/core/vecinos.lua) =====
	{
		id = "neighbour_cherrygrove", optional = true, opensAfter = "neighbour_talk", kind = "defeat", species = {"Grumpig"}, count = 15, giver = "Marisol, joyera",
		area = {fromX = 2797, toX = 3137, fromY = 1131, toY = 1471, fromZ = 5, toZ = 9},
		title = "Perlas prestadas",
		text = "Los Grumpig llevan perlas negras en la frente, y en Ciudad Cerezo cada semana falta una del escaparate de Marisol. Derrota 15 Grumpig alrededor de la ciudad.",
		reward = {exp = 400000, money = 25000, items = {{id = 26688, count = 20}}},
		map = {{2941, 1271, 7, nil, "Grumpig"}},
		onComplete = function(player) progressionOnNeighbour(player) end,
	},
	{
		id = "neighbour_azalea", optional = true, opensAfter = "neighbour_talk", kind = "defeat", species = {"Jumpluff"}, count = 25, giver = "Jacinto, cartero jubilado",
		area = {fromX = 2425, toX = 2765, fromY = 1261, toY = 1601, fromZ = 5, toZ = 9},
		title = "Achis!",
		text = "Las pelusas de los Jumpluff cubren Pueblo Azalea y Jacinto lleva un mes estornudando. Derrota 25 Jumpluff al sureste del pueblo antes de que pierda el bigote.",
		reward = {exp = 420000, money = 25000, items = {{id = 26688, count = 20}}},
		map = {{2615, 1474, 7, nil, "Jumpluff"}},
		onComplete = function(player) progressionOnNeighbour(player) end,
	},
	{
		id = "neighbour_goldenrod", optional = true, opensAfter = "neighbour_talk", kind = "catch", species = {"Buneary"}, count = 1, giver = "Olga, la del tercer piso",
		title = "Se busca compania",
		text = "Olga vive sola en un tercer piso de Ciudad Trigal y quiere saber si un Buneary se acostumbraria a la ciudad. Captura uno al noreste y llevalo de visita.",
		reward = {exp = 440000, money = 27500, items = {{id = 26688, count = 20}}},
		map = {{2472, 1180, 7, nil, "Buneary"}},
		onComplete = function(player) progressionOnNeighbour(player) end,
	},
	{
		id = "neighbour_ecruteak", optional = true, opensAfter = "neighbour_talk", kind = "defeat", species = {"Bibarel"}, count = 25, giver = "Arno, jardinero",
		area = {fromX = 2565, toX = 2905, fromY = 846, toY = 1186, fromZ = 5, toZ = 9},
		title = "El estanque seco",
		text = "El estanque de Ciudad Iris baja un palmo cada noche. Rio arriba, los Bibarel estan construyendo la presa de su vida. Derrota 25 Bibarel al este de la ciudad.",
		reward = {exp = 460000, money = 27500, items = {{id = 26688, count = 25}}},
		map = {{2791, 1025, 7, nil, "Bibarel"}},
		onComplete = function(player) progressionOnNeighbour(player) end,
	},
	{
		id = "neighbour_cianwood", optional = true, opensAfter = "neighbour_talk", kind = "catch", species = {"Kecleon"}, count = 1, giver = "Lidia, boticaria",
		title = "Alguien que no se ve",
		text = "En la botica de Lidia desaparecen las pastillas de menta y nunca hay nadie. Solo una raya roja que se mueve por la pared. Captura un Kecleon al este de Ciudad Orquidea para demostrar que no son imaginaciones.",
		reward = {exp = 480000, money = 30000, items = {{id = 26688, count = 25}}},
		map = {{2264, 1196, 7, nil, "Kecleon"}},
		onComplete = function(player) progressionOnNeighbour(player) end,
	},
	{
		id = "neighbour_olivine", optional = true, opensAfter = "neighbour_talk", kind = "defeat", species = {"Toxicroak"}, count = 25, giver = "Noa, pescadora",
		area = {fromX = 2172, toX = 2512, fromY = 973, toY = 1313, fromZ = 5, toZ = 9},
		title = "Concierto de ranas",
		text = "Cada noche los Toxicroak croan hasta el amanecer al noreste de Ciudad Olivo. Los pescadores salen al mar dormidos. Derrota 25 Toxicroak para que el puerto pueda descansar.",
		reward = {exp = 500000, money = 30000, items = {{id = 26688, count = 25}}},
		map = {{2375, 1109, 7, nil, "Toxicroak"}},
		onComplete = function(player) progressionOnNeighbour(player) end,
	},
	{
		id = "neighbour_mahogany", optional = true, opensAfter = "neighbour_talk", kind = "defeat", species = {"Rotom"}, count = 15, giver = "Elias, reparatodo",
		area = {fromX = 2776, toX = 3116, fromY = 838, toY = 1178, fromZ = 5, toZ = 9},
		title = "La nevera canta",
		text = "En Ciudad Caoba los electrodomesticos hacen lo que quieren: son los Rotom, que se meten dentro. Derrota 15 Rotom al sur de la ciudad para que Elias pueda cerrar el taller a su hora.",
		reward = {exp = 530000, money = 32500, items = {{id = 26688, count = 30}}},
		map = {{2900, 1084, 7, nil, "Rotom"}},
		onComplete = function(player) progressionOnNeighbour(player) end,
	},
	{
		id = "neighbour_blackthorn", optional = true, opensAfter = "neighbour_talk", kind = "catch", species = {"Smeargle"}, count = 1, giver = "Bastian, pintor de fachadas",
		title = "Pintadas",
		text = "Bastian pinta de blanco una fachada de Ciudad Endrino y al dia siguiente amanece llena de huellas verdes. Captura un Smeargle al este de la ciudad: quiere conocer al artista.",
		reward = {exp = 570000, money = 35000, items = {{id = 26688, count = 30}}},
		map = {{3210, 935, 7, nil, "Smeargle"}},
		onComplete = function(player) progressionOnNeighbour(player) end,
	},
	{
		id = "neighbours_johto", optional = true, opensAfter = "neighbour_talk", kind = "explore", place = "neighbours", johto = true, count = 8, giver = "Profesor Elm",
		title = "La vuelta a Johto en ocho favores",
		text = "Elm dice que Johto no se conoce por sus gimnasios, sino por su gente. Ayuda a los vecinos de Ciudad Cerezo, Pueblo Azalea, Ciudad Trigal, Ciudad Iris, Ciudad Orquidea, Ciudad Olivo, Ciudad Caoba y Ciudad Endrino. Los encontraras en sus Centros Pokemon.",
		reward = {exp = 1500000, money = 200000, packs = 5},
		map = {{2973, 1301, 7, "Marisol, joyera"}, {2592, 1433, 7, "Jacinto, cartero jubilado"}, {2422, 1214, 7, "Olga, la del tercer piso"}, {2740, 1018, 7, "Arno, jardinero"}, {2186, 1197, 7, "Lidia, boticaria"}, {2338, 1144, 7, "Noa, pescadora"}, {2951, 1009, 7, "Elias, reparatodo"}, {3173, 955, 7, "Bastian, pintor de fachadas"}},
	},
	-- ===== Nacara (lib/core/atlan.lua): la ciudad sumergida entre Ciudad Azulona y Ciudad Azafran ===== (al final: el progreso se guarda por posicion en esta lista)
	{
		id = "atlan_enter", optional = true, opensAfter = "go_fuchsia", kind = "explore", place = "atlan", count = 1, giver = "Coralia, la buceadora",
		title = "Luces bajo las boyas",
		text = "En la costa oeste de Ciudad Azafran, Coralia ha visto luces en el fondo del mar. Surfea hasta una boya roja, usala para bajar y encuentra la plaza de Nacara, la ciudad sumergida.",
		reward = {exp = 120000, money = 5000, items = {{id = 27643, count = 20}}},
		map = {{1003, 1014, 7, "Coralia"}, {949, 1006, 7, "Boya de Nacara"}},
	},
	{
		id = "atlan_calm", optional = true, opensAfter = "atlan_enter", kind = "defeat", species = {"Gyarados", "Blastoise", "Qwilfish", "Golduck"}, count = 30, giver = "Coralia, la buceadora",
		area = {fromX = 888, toX = 1015, fromY = 969, toY = 1050, fromZ = 8, toZ = 8},
		title = "Aguas revueltas",
		text = "Los Pokemon que se mudaron a Nacara no quieren visitas. Derrota 30 entre Gyarados, Blastoise, Qwilfish y Golduck en el fondo del mar.",
		reward = {exp = 160000, money = 6000, items = {{id = 26659, count = 20}}},
		map = {{949, 1006, 8, "Nacara", "Gyarados"}},
	},
	{
		id = "atlan_pearl", optional = true, opensAfter = "atlan_calm", kind = "explore", place = "atlan_pearl", count = 1, giver = "Coralia, la buceadora",
		title = "La perla del templo",
		text = "Al norte de la plaza de Nacara sigue en pie un templo. Dicen que dentro hay una almeja gigante con la perla que iluminaba la ciudad. Encuentrala.",
		reward = {exp = 180000, money = 7000, items = {{id = 26688, count = 20}}},
		map = {{949, 983, 8, "Templo de Nacara"}},
	},
}

-- ===================== Bono de las medallas =====================
-- Cada medalla da a los Pokemon del jugador de ese tipo +5% de dano y +5% de aguante
-- (el dano que reciben se divide entre 1.05). Se aplica en creaturescripts/scripts/monsterhealthchange.lua.
-- Vale para todos los jugadores con la medalla, sigan o no la historia nueva.
badgeBonusPercent = 0.05
badgeBonuses = {
	{badge = "boulderBadge", type = "rock", typeName = "Roca", medal = "Medalla Roca"},
	{badge = "cascadeBadge", type = "water", typeName = "Agua", medal = "Medalla Cascada"},
	{badge = "thunderBadge", type = "electric", typeName = "Electrico", medal = "Medalla Trueno"},
	{badge = "rainbowBadge", type = "grass", typeName = "Planta", medal = "Medalla Arcoiris"},
	{badge = "soulBadge", type = "poison", typeName = "Veneno", medal = "Medalla Alma"},
	{badge = "marshBadge", type = "psychic", typeName = "Psiquico", medal = "Medalla Pantano"},
	{badge = "volcanoBadge", type = "fire", typeName = "Fuego", medal = "Medalla Volcan"},
	{badge = "earthBadge", type = "ground", typeName = "Tierra", medal = "Medalla Tierra"},
	{badge = "zephyrBadge", type = "flying", typeName = "Volador", medal = "Medalla Cefiro"},
	{badge = "hiveBadge", type = "bug", typeName = "Bicho", medal = "Medalla Colmena"},
	{badge = "plainBadge", type = "normal", typeName = "Normal", medal = "Medalla Llanura"},
	{badge = "fogBadge", type = "ghost", typeName = "Fantasma", medal = "Medalla Niebla"},
	{badge = "stormBadge", type = "fighting", typeName = "Lucha", medal = "Medalla Tormenta"},
	{badge = "mineralBadge", type = "steel", typeName = "Acero", medal = "Medalla Mineral"},
	{badge = "glacierBadge", type = "ice", typeName = "Hielo", medal = "Medalla Glaciar"},
	{badge = "risingBadge", type = "dragon", typeName = "Dragon", medal = "Medalla Dragon"},
}

local function hasBadge(player, badgeKey)
	local quest = quests and quests[badgeKey]
	return quest and player:getStorageValue(quest.prizes[1].uid) > 0 or false
end

function getBadgeBonusByKey(badgeKey)
	for _, bonus in ipairs(badgeBonuses) do
		if bonus.badge == badgeKey then
			return bonus
		end
	end
	return nil
end

-- fraccion extra (0.05 por medalla) para un Pokemon del jugador con esos tipos
function getBadgeTypeBonus(player, race1, race2)
	if not player or not player:isPlayer() then
		return 0
	end
	local total = 0
	for _, bonus in ipairs(badgeBonuses) do
		if (bonus.type == race1 or bonus.type == race2) and hasBadge(player, bonus.badge) then
			total = total + badgeBonusPercent
		end
	end
	return total
end

-- ventana con las medallas del jugador y sus bonos (talkaction !medallas)
function Player.sendBadgeBonuses(self)
	local percent = math.floor(badgeBonusPercent * 100 + 0.5)
	local lines = {}
	for _, bonus in ipairs(badgeBonuses) do
		if hasBadge(self, bonus.badge) then
			lines[#lines + 1] = T(self, "badge.line", TPhrase(self, bonus.medal), percent, TPhrase(self, bonus.typeName))
		end
	end
	local message
	if #lines == 0 then
		message = T(self, "badge.none", percent)
	else
		message = T(self, "badge.list", table.concat(lines, "\n"))
	end
	local window = ModalWindow(6120, T(self, "badge.title"), message)
	window:addButton(1, T(self, "badge.close"))
	window:setDefaultEnterButton(1)
	window:setDefaultEscapeButton(1)
	window:sendToPlayer(self)
end

-- ventana al ganar una medalla (la llama progressionOnBadge, tambien fuera de la historia)
local function announceBadgeBonus(player, badgeKey)
	local bonus = getBadgeBonusByKey(badgeKey)
	if not bonus then
		return
	end
	local percent = math.floor(badgeBonusPercent * 100 + 0.5)
	local medal = TPhrase(player, bonus.medal)
	local window = ModalWindow(6121, T(player, "badge.won_title", medal),
		T(player, "badge.won", medal, TPhrase(player, bonus.typeName), percent, percent))
	window:addButton(1, T(player, "badge.great"))
	window:setDefaultEnterButton(1)
	window:setDefaultEscapeButton(1)
	window:sendToPlayer(player)
end

-- dano extra de los Pokemon de gimnasio (id de la criatura -> multiplicador)
gymSummonDamage = gymSummonDamage or {}
-- Pokemon de Lider en una revancha amistosa: no dan experiencia (events/scripts/player.lua)
gymNoExpSummons = gymNoExpSummons or {}

local function clean(text)
	return (tostring(text or ""):gsub("[|\n\r]", " "))
end

local function formatNumber(n)
	local s = tostring(math.floor(n))
	local result = s:reverse():gsub("(%d%d%d)", "%1."):reverse()
	return (result:gsub("^%.", ""))
end

local function speciesName(name)
	name = tostring(name or ""):lower()
	if name:sub(1, 6) == "shiny " then
		name = name:sub(7)
	end
	return name
end

function Player.isOnProgression(self)
	return self:getStorageValue(PROGRESSION_STORAGE) == 1
end

local function taskState(player, index)
	return player:getStorageValue(PROGRESSION_TASK_STATE + index)
end

local function taskProgress(player, index)
	return math.max(0, player:getStorageValue(PROGRESSION_TASK_PROGRESS + index))
end

-- la tarea activa principal (si solo hay opcionales activas, la primera de ellas)
function progressionGetActiveTask(player)
	local firstOptional, firstOptionalTask
	for index, task in ipairs(progressionTasks) do
		if taskState(player, index) == 1 then
			if not task.optional then
				return index, task
			end
			if not firstOptional then
				firstOptional, firstOptionalTask = index, task
			end
		end
	end
	return firstOptional, firstOptionalTask
end

-- todas las tareas activas (la principal y las opcionales): {{index, task}, ...}
function progressionGetActiveTasks(player)
	local list = {}
	for index, task in ipairs(progressionTasks) do
		if taskState(player, index) == 1 and not task.disabled then
			list[#list + 1] = {index = index, task = task}
		end
	end
	return list
end

-- siguiente tarea principal despues de index (saltando desactivadas) y la primera opcional que haya antes
local function nextMainTask(index)
	local optionalTask
	local nextIndex = index + 1
	while progressionTasks[nextIndex] do
		local task = progressionTasks[nextIndex]
		if not task.disabled then
			if task.optional and (task.opensWith or task.opensAfter) then
				-- se abre con la principal anterior: no se anuncia otra vez
			elseif task.optional then
				optionalTask = optionalTask or task
			else
				return nextIndex, task, optionalTask
			end
		end
		nextIndex = nextIndex + 1
	end
	return nil, nil, optionalTask
end

local function rewardText(task, player)
	if task.rewardText then
		return TTask(player, task, "rewardText")
	end
	local parts = {}
	local reward = task.reward or {}
	if reward.exp and reward.exp > 0 then
		parts[#parts + 1] = formatNumber(reward.exp) .. " exp"
	end
	if reward.money and reward.money > 0 then
		parts[#parts + 1] = formatNumber(reward.money) .. " $"
	end
	for _, item in ipairs(reward.items or {}) do
		local itemType = ItemType(item.id)
		local name = itemType and TItem(player, itemType:getName()) or ("item " .. item.id)
		parts[#parts + 1] = item.count .. "x " .. name
	end
	if reward.packs then
		parts[#parts + 1] = T(player, reward.packs == 1 and "packs.reward" or "packs.rewards", reward.packs)
	end
	return table.concat(parts, ", ")
end

local function findTown(key)
	key = key:lower()
	for _, town in ipairs(Game.getTowns()) do
		if town:getName():lower():find(key, 1, true) then
			return town
		end
	end
	return nil
end

local checkTaskDone

-- puntos del boton "Ver en el mapa": "x:y:z:texto;..." y el nombre del Pokemon para el icono
local function mapText(text)
	return (tostring(text or ""):gsub("[|:;\n\r]", " "))
end

-- con jugador, de las zonas de un Pokemon solo se mandan las mas cercanas a el (el mapa se centraba en
-- zonas lejanas de la superficie aunque hubiera una al lado en otro piso, p. ej. los Clefairy de Mt. Moon)
TASK_MAP_NEAREST_ZONES = 3

function taskMapPoints(task, player)
	local parts = {}
	local icon = ""
	if task.map then
		for _, p in ipairs(task.map) do
			-- p[5] (opcional): Pokemon cuyo retrato usa ese marcador
			parts[#parts + 1] = p[1] .. ":" .. p[2] .. ":" .. p[3] .. ":" .. mapText(p[4] and TPhrase(player, p[4]) or TTask(player, task, "title"))
				.. (p[5] and (":" .. mapText(p[5])) or "")
		end
	elseif (task.kind == "catch" or task.kind == "defeat") and task.species and pokedexGetLocationString then
		local zones = {}
		for _, species in ipairs(task.species) do
			for zone in pokedexGetLocationString(species):gmatch("[^;]+") do
				local x, y, z, count, town = zone:match("^(%-?%d+):(%-?%d+):(%-?%d+):(%d+):(.*)$")
				if x then
					zones[#zones + 1] = {x = tonumber(x), y = tonumber(y), z = tonumber(z),
						text = mapText(T(player, town ~= "" and "story.zone_near" or "story.zone", species, count, TTown(player, town)))}
				end
			end
		end
		if player then
			local pos = player:getPosition()
			for _, zone in ipairs(zones) do
				zone.dist = math.max(math.abs(zone.x - pos.x), math.abs(zone.y - pos.y)) + math.abs(zone.z - pos.z) * 15
			end
			table.sort(zones, function(a, b) return a.dist < b.dist end)
			while #zones > TASK_MAP_NEAREST_ZONES do
				table.remove(zones)
			end
		end
		for _, zone in ipairs(zones) do
			parts[#parts + 1] = zone.x .. ":" .. zone.y .. ":" .. zone.z .. ":" .. zone.text
		end
		icon = task.species[1]
	elseif task.kind == "reach" then
		local town = findTown(task.town)
		if town then
			local pos = town:getTemplePosition()
			parts[#parts + 1] = pos.x .. ":" .. pos.y .. ":" .. pos.z .. ":" .. mapText(TTown(player, town:getName()))
		end
	end
	return table.concat(parts, ";"), mapText(icon)
end

-- ===================== Envio al cliente =====================
-- Formato: primera linea "cap|nivel|texto" (nivel 0 = sin tope), despues una tarea por linea:
-- indice|estado(1 activa, 2 hecha)|tipo|quien|titulo|texto|progreso|total|recompensa|mapa|icono|opcional
function Player.sendTasks(self)
	if not self:isOnProgression() then
		return
	end
	-- si la tarea activa se ha desactivado, se salta a la siguiente (sin recompensa)
	local activeIndex, activeTask = progressionGetActiveTask(self)
	if activeIndex and activeTask.disabled then
		self:setStorageValue(PROGRESSION_TASK_STATE + activeIndex, 2)
		progressionActivateNext(self, activeIndex)
		return
	end
	-- medalla o ciudad conseguida por otro camino (GM, antes de existir la tarea...)
	if activeIndex and (activeTask.kind == "badge" or activeTask.kind == "reach") and checkTaskDone(self, activeIndex) then
		return
	end
	-- medalla de un gimnasio posterior ya conseguida (se gano al lider antes de hacer las tareas previas,
	-- p. ej. antes de existir la regla de progressionOnBadge): se cierran las tareas hasta ese gimnasio
	if activeIndex then
		for index = activeIndex + 1, #progressionTasks do
			local task = progressionTasks[index]
			local quest = task.kind == "badge" and not task.disabled and quests[task.badge]
			if quest and self:getStorageValue(quest.prizes[1].uid) > 0 then
				progressionCompleteThroughBadge(self, index)
				return
			end
		end
	end
	-- tarea opcional activa sin su principal (personajes de antes de existir las opcionales)
	if activeIndex and activeTask.optional then
		local mainIndex = nextMainTask(activeIndex)
		if mainIndex and taskState(self, mainIndex) ~= 1 and taskState(self, mainIndex) ~= 2 then
			progressionActivateNext(self, activeIndex)
			return
		end
	end
	-- sin tarea activa pero con tareas nuevas despues de la ultima hecha (se anaden al final)
	if not activeIndex then
		local lastDone = 0
		for index = 1, #progressionTasks do
			if taskState(self, index) == 2 then
				lastDone = index
			end
		end
		-- (las de opensAfter no cuentan: las abre completeTask)
		for index = lastDone + 1, lastDone > 0 and #progressionTasks or 0 do
			if not progressionTasks[index].opensAfter and not progressionTasks[index].disabled then
				progressionActivateNext(self, lastDone)
				return
			end
		end
	end
	local lines = {}
	local cap = progressionGetLevelCap(self)
	if cap then
		lines[1] = "cap|" .. cap.maxLevel .. "|" .. clean(T(self, "story.cap_panel", cap.maxLevel, TPhrase(self, cap.medal)))
	else
		lines[1] = "cap|0|"
	end
	for index, task in ipairs(progressionTasks) do
		local state = taskState(self, index)
		if (state == 1 or state == 2) and not task.disabled then
			local total = task.count or 1
			local progress = state == 2 and total or taskProgress(self, index)
			local mapPoints, mapIcon = "", ""
			if state == 1 then
				mapPoints, mapIcon = taskMapPoints(task, self)
			end
			lines[#lines + 1] = table.concat({index, state, task.kind, clean(TPhrase(self, task.giver)), clean(TTask(self, task, "title")),
				-- las hechas van sin descripcion: con todas, el mensaje pasaba del tope y no llegaba
				state == 1 and clean(TTask(self, task, "text")) or "", progress, total, clean(rewardText(task, self)), mapPoints, mapIcon,
				task.optional and 1 or 0}, "|")
		end
	end
	-- si aun asi no cabe, se quitan las hechas mas antiguas (la linea 1 es el tope de nivel)
	local message = table.concat(lines, "\n")
	local oldest = 2
	while #message > EXTENDED_OPCODE_MAX_LENGTH and lines[oldest] do
		if lines[oldest]:match("^%d+|2|") then
			table.remove(lines, oldest)
			message = table.concat(lines, "\n")
		else
			oldest = oldest + 1
		end
	end
	-- con muchas opcionales abiertas aun puede pasarse: a las ultimas se les quita la descripcion (no el titulo ni el mapa)
	for index = #lines, 2, -1 do
		if #message <= EXTENDED_OPCODE_MAX_LENGTH then
			break
		end
		local head, tail = lines[index]:match("^(%d+|1|[^|]*|[^|]*|[^|]*|)[^|]*(|.*|1)$")
		if head then
			lines[index] = head .. tail
			message = table.concat(lines, "\n")
		end
	end
	self:sendExtendedOpcode(OPCODE_TASKS, message)
end

-- ventana de mision completada: "titulo|recompensa|tipo|quien|titulo|texto|aspecto|mapa" de la siguiente
-- (los campos de la siguiente van vacios si no queda ninguna). El cliente las pone en cola.
local function giverLook(giver)
	for _, entry in ipairs(progressionGiverOutfits) do
		if tostring(giver):sub(1, #entry.prefix) == entry.prefix then
			return table.concat(entry.look, ",")
		end
	end
	return ""
end

function progressionSendTaskDone(player, task, index)
	local nextIndex, nextTask, optionalTask
	for otherIndex, other in ipairs(progressionTasks) do
		if other.opensAfter == task.id and not other.disabled then
			nextIndex, nextTask = otherIndex, other
			break
		end
	end
	if nextIndex then
		-- la que se abre al acabar esta
	elseif task.optional then
		-- al acabar una opcional, la siguiente es la principal que ya estaba activa
		for _, entry in ipairs(progressionGetActiveTasks(player)) do
			if not entry.task.optional and entry.index ~= index then
				nextIndex, nextTask = entry.index, entry.task
				break
			end
		end
	else
		nextIndex, nextTask, optionalTask = nextMainTask(index)
		if nextTask and not optionalTask then
			for _, other in ipairs(progressionTasks) do
				if other.opensWith == nextTask.id and not other.disabled then
					optionalTask = other
					break
				end
			end
		end
	end
	local fields = {clean(TTask(player, task, "title")), clean(rewardText(task, player))}
	if nextIndex then
		local points = taskMapPoints(nextTask, player)
		fields[#fields + 1] = nextTask.kind
		fields[#fields + 1] = clean(TPhrase(player, nextTask.giver))
		fields[#fields + 1] = clean(TTask(player, nextTask, "title"))
		fields[#fields + 1] = clean(TTask(player, nextTask, "text"))
		fields[#fields + 1] = giverLook(nextTask.giver)
		fields[#fields + 1] = points ~= "" and "1" or "0"
	else
		for _ = 1, 6 do fields[#fields + 1] = "" end
	end
	-- campo 9: tarea opcional que se abre a la vez (p. ej. el entrenamiento antes del gimnasio)
	fields[#fields + 1] = optionalTask and clean(TTask(player, optionalTask, "title") .. ": " .. TTask(player, optionalTask, "text")) or ""
	-- campo 10, solo la Liga: ventana de campeon con "gold;experiencia;runas;gold semanal" (primera victoria)
	if task.id == "league" and weeklyReward then
		local level = quests.indigoLeague.level
		local weeklyGold = math.floor(weeklyReward.moneyPerLevel * level)
		local weeklyExp = math.floor(getNeededExp(level + weeklyReward.expLevels) - getNeededExp(level))
		local reward = task.reward or {}
		fields[#fields + 1] = table.concat({
			formatNumber(weeklyReward.leagueFirstWinMoney + weeklyGold + (reward.money or 0)),
			formatNumber(weeklyExp + (reward.exp or 0)),
			weeklyReward.leagueRunes, formatNumber(weeklyGold),
		}, ";")
	end
	player:sendExtendedOpcode(OPCODE_TASK_DONE, table.concat(fields, "|"))
end

-- ===================== Estados =====================

local function activateTask(player, index)
	local task = progressionTasks[index]
	if not task then
		return
	end
	player:setStorageValue(PROGRESSION_TASK_STATE + index, 1)
	player:setStorageValue(PROGRESSION_TASK_PROGRESS + index, 0)
	if task.optional then
		-- la opcional se queda abierta y se activa tambien la siguiente principal
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "story.optional_task", TTask(player, task, "title")))
		progressionActivateNext(player, index)
		return
	end
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "story.new_task", TTask(player, task, "title")))
	-- opcionales que se abren a la vez que esta principal (opensWith = su id)
	for optionalIndex, optionalTask in ipairs(progressionTasks) do
		if optionalTask.opensWith == task.id and not optionalTask.disabled
			and taskState(player, optionalIndex) ~= 1 and taskState(player, optionalIndex) ~= 2 then
			player:setStorageValue(PROGRESSION_TASK_STATE + optionalIndex, 1)
			player:setStorageValue(PROGRESSION_TASK_PROGRESS + optionalIndex, 0)
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "story.optional_task", TTask(player, optionalTask, "title")))
		end
	end
	if not checkTaskDone(player, index) then
		player:sendTasks()
	end
end

-- abre las opcionales que van despues de esa (opensAfter), sin tocar las que ya se abrieron
function progressionOpenAfter(player, id)
	for index, task in ipairs(progressionTasks) do
		if task.opensAfter == id and not task.disabled and taskState(player, index) ~= 1 and taskState(player, index) ~= 2 then
			player:setStorageValue(PROGRESSION_TASK_STATE + index, 1)
			player:setStorageValue(PROGRESSION_TASK_PROGRESS + index, 0)
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "story.optional_task", TTask(player, task, "title")))
			if task.kind == "chests" then
				progressionOnChest(player) -- puede que ya haya abierto alguno
			end
		end
	end
end

-- abre una opcional suelta (las de los vecinos, al hablar con ellos). true si no la tenia
function progressionOpenTask(player, id)
	for index, task in ipairs(progressionTasks) do
		if task.id == id then
			if task.disabled or taskState(player, index) == 1 or taskState(player, index) == 2 then
				return false
			end
			player:setStorageValue(PROGRESSION_TASK_STATE + index, 1)
			player:setStorageValue(PROGRESSION_TASK_PROGRESS + index, 0)
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "story.optional_task", TTask(player, task, "title")))
			return true
		end
	end
	return false
end

local function completeTask(player, index)
	local task = progressionTasks[index]
	if not task or taskState(player, index) ~= 1 then
		return
	end
	player:setStorageValue(PROGRESSION_TASK_STATE + index, 2)
	local reward = task.reward or {}
	if reward.money and reward.money > 0 then
		player:addMoney(reward.money)
	end
	for _, item in ipairs(reward.items or {}) do
		player:addItem(item.id, item.count)
	end
	if reward.packs and TCG_ENABLED then
		tcgGivePacks(player, reward.packs)
	end
	if reward.exp and reward.exp > 0 then
		player:addExperience(reward.exp, true)
	end
	if task.onComplete then
		task.onComplete(player)
	end
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "story.task_done", TTask(player, task, "title"), rewardText(task, player)))
	player:getPosition():sendMagicEffect(CONST_ME_FIREWORK_YELLOW)
	-- el aviso va antes de activar la siguiente: si esa se completa sola, su aviso llega despues (en orden)
	progressionSendTaskDone(player, task, index)
	progressionOpenAfter(player, task.id)
	if task.optional then
		-- la principal ya estaba activa
		player:sendTasks()
		return
	end
	progressionActivateNext(player, index)
end

-- activa la siguiente tarea que no este desactivada
function progressionActivateNext(player, index)
	local nextIndex = index + 1
	while progressionTasks[nextIndex] do
		local task = progressionTasks[nextIndex]
		if task.disabled then
			player:setStorageValue(PROGRESSION_TASK_STATE + nextIndex, 2)
		elseif not task.opensAfter and not (task.opensWith and (taskState(player, nextIndex) == 1 or taskState(player, nextIndex) == 2)) then
			break
		end
		-- (una opcional que ya se abrio con la principal anterior se queda como esta)
		nextIndex = nextIndex + 1
	end
	if progressionTasks[nextIndex] then
		activateTask(player, nextIndex)
	else
		player:sendTasks()
	end
end

-- Al entrar: si una principal paso a ser opcional y el jugador la tenia activa, se quedaria sin
-- principal. En ese caso se abre la siguiente.
function progressionRepairChain(player)
	local optionalIndex
	for _, entry in ipairs(progressionGetActiveTasks(player)) do
		if not entry.task.optional then
			return
		end
		optionalIndex = optionalIndex or entry.index
	end
	if not optionalIndex then
		return
	end
	local nextIndex = nextMainTask(optionalIndex)
	if nextIndex and taskState(player, nextIndex) ~= 1 and taskState(player, nextIndex) ~= 2 then
		progressionActivateNext(player, optionalIndex)
	end
end

-- true si la tarea con ese id ya esta hecha (o el jugador no sigue la historia)
function progressionIsTaskDone(player, id)
	if not player:isOnProgression() then
		return true
	end
	for index, task in ipairs(progressionTasks) do
		if task.id == id then
			return taskState(player, index) == 2
		end
	end
	return true
end

function progressionForceComplete(player, index)
	completeTask(player, index)
end

-- Pruebas (GM, /progreso ir <id>): salta a una tarea. Las anteriores quedan hechas sin recompensa
-- y se ponen las medallas de los gimnasios anteriores (solo el storage, sin el objeto medalla).
function progressionJumpTo(player, id)
	local target
	for index, task in ipairs(progressionTasks) do
		if task.id == id then
			target = index
			break
		end
	end
	if not target then
		return false
	end
	player:setStorageValue(PROGRESSION_STORAGE, 1)
	player:setStorageValue(PROGRESSION_STARTER_STORAGE, 1)
	for index, task in ipairs(progressionTasks) do
		local done = index < target
		player:setStorageValue(PROGRESSION_TASK_STATE + index, done and 2 or -1)
		player:setStorageValue(PROGRESSION_TASK_PROGRESS + index, -1)
		if task.kind == "badge" and quests[task.badge] then
			player:setStorageValue(quests[task.badge].prizes[1].uid, done and 1 or 0)
		end
	end
	activateTask(player, target)
	if player.sendNextGym then
		player:sendNextGym()
	end
	return true
end

function progressionTaskIds()
	local ids = {}
	for _, task in ipairs(progressionTasks) do
		if not task.disabled then
			ids[#ids + 1] = task.id
		end
	end
	return ids
end

-- comprueba si una tarea activa ya esta cumplida (al activarla puede estarlo)
checkTaskDone = function(player, index)
	local task = progressionTasks[index]
	if not task or taskState(player, index) ~= 1 then
		return false
	end
	local done = false
	if task.kind == "reach" then
		local town = findTown(task.town)
		done = town and player:hasDiscoveredTown(town:getId()) or false
	elseif task.kind == "badge" then
		local quest = quests[task.badge]
		done = quest and player:getStorageValue(quest.prizes[1].uid) > 0 or false
	elseif task.kind == "catch" or task.kind == "defeat" then
		done = taskProgress(player, index) >= (task.count or 1)
	end
	if done then
		completeTask(player, index)
	end
	return done
end

function progressionStart(player)
	player:setStorageValue(PROGRESSION_STORAGE, 1)
	for index = 1, #progressionTasks do
		player:setStorageValue(PROGRESSION_TASK_STATE + index, -1)
		player:setStorageValue(PROGRESSION_TASK_PROGRESS + index, -1)
	end
	player:setStorageValue(PROGRESSION_STARTER_STORAGE, -1)
	activateTask(player, 1)
end

-- ===================== Eventos del juego =====================
local function catchTaskProgress(player, index, task, name)
	local species = speciesName(name)
	local matches = false
	if task.species then
		for _, wanted in ipairs(task.species) do
			if wanted:lower() == species then
				matches = true
				break
			end
		end
	end
	if not matches and task.types then
		local monsterType = MonsterType(name)
		if monsterType then
			local race1, race2 = monsterType:getRaceName(), monsterType:getRace2Name()
			for _, wanted in ipairs(task.types) do
				if race1 == wanted or race2 == wanted then
					matches = true
					break
				end
			end
		end
	end
	if not matches then
		return
	end
	local progress = taskProgress(player, index) + 1
	player:setStorageValue(PROGRESSION_TASK_PROGRESS + index, progress)
	local total = task.count or 1
	if progress < total then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, TTask(player, task, "title") .. ": " .. progress .. "/" .. total)
		player:sendTasks()
	else
		checkTaskDone(player, index)
	end
end

function progressionOnCatch(player, name)
	if not player:isOnProgression() then
		return
	end
	for _, entry in ipairs(progressionGetActiveTasks(player)) do
		if entry.task.kind == "catch" and taskState(player, entry.index) == 1 then
			catchTaskProgress(player, entry.index, entry.task, name)
		elseif entry.task.orCatch and taskState(player, entry.index) == 1 then
			-- otra forma de cumplirla: capturar uno de estos (la Torre Pokemon: un Haunter)
			local species = speciesName(name)
			for _, wanted in ipairs(entry.task.orCatch) do
				if wanted:lower() == species then
					player:setStorageValue(PROGRESSION_TASK_PROGRESS + entry.index, entry.task.count or 1)
					checkTaskDone(player, entry.index)
					break
				end
			end
		end
	end
end

function progressionOnCatchById(playerId, name)
	local player = Player(playerId)
	if player then
		progressionOnCatch(player, name)
	end
end

-- un salvaje derrotado por el jugador o por su Pokemon (creaturescripts/scripts/corpselevel.lua)
local function defeatTaskProgress(player, index, task, name)
	if task.species or task.types then
		local species = speciesName(name)
		local matches = false
		for _, wanted in ipairs(task.species or {}) do
			if wanted:lower() == species then
				matches = true
				break
			end
		end
		if not matches and task.types then
			local monsterType = MonsterType(name)
			if monsterType then
				local race1, race2 = monsterType:getRaceName(), monsterType:getRace2Name()
				for _, wanted in ipairs(task.types) do
					if race1 == wanted or race2 == wanted then
						matches = true
						break
					end
				end
			end
		end
		if not matches then
			return
		end
	end
	local progress = taskProgress(player, index) + 1
	player:setStorageValue(PROGRESSION_TASK_PROGRESS + index, progress)
	local total = task.count or 1
	if progress < total then
		if progress % 5 == 0 or total - progress <= 3 then
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, TTask(player, task, "title") .. ": " .. progress .. "/" .. total)
		end
		player:sendTasks()
	else
		checkTaskDone(player, index)
	end
end

local function insideArea(area, position)
	return position and position.z >= area.fromZ and position.z <= area.toZ and position.x >= area.fromX and position.x <= area.toX
		and position.y >= area.fromY and position.y <= area.toY
end

-- position = donde ha caido el salvaje (para las tareas con area, como la Zona Safari)
function progressionOnDefeat(player, name, position)
	if not player:isOnProgression() then
		return
	end
	for _, entry in ipairs(progressionGetActiveTasks(player)) do
		if entry.task.kind == "defeat" and taskState(player, entry.index) == 1
				and (not entry.task.area or insideArea(entry.task.area, position)) then
			defeatTaskProgress(player, entry.index, entry.task, name)
		end
	end
end

-- al llegar a un sitio (tareas "explore")
function progressionOnPlace(player, place)
	if not player:isOnProgression() then
		return
	end
	for _, entry in ipairs(progressionGetActiveTasks(player)) do
		if entry.task.kind == "explore" and entry.task.place == place then
			progressionForceComplete(player, entry.index)
		end
	end
end

-- al acabar el encargo de un vecino: cuenta para el premio de su region
function progressionOnNeighbour(player)
	for _, entry in ipairs(progressionGetActiveTasks(player)) do
		if entry.task.place == "neighbours" then
			local done = neighboursDone(player, entry.task.johto)
			player:setStorageValue(PROGRESSION_TASK_PROGRESS + entry.index, done)
			if done >= entry.task.count then
				progressionForceComplete(player, entry.index)
			end
		end
	end
end

-- al abrir un cofre de mision (Player:giveQuestPrize): cuenta los de las Hondas
function progressionOnChest(player)
	if not player:isOnProgression() then
		return
	end
	for _, entry in ipairs(progressionGetActiveTasks(player)) do
		if entry.task.kind == "chests" then
			local opened, total = hondasChestsOpened(player)
			if opened > taskProgress(player, entry.index) then
				player:setStorageValue(PROGRESSION_TASK_PROGRESS + entry.index, opened)
				if opened >= total then
					progressionForceComplete(player, entry.index)
				else
					player:sendTextMessage(MESSAGE_EVENT_ADVANCE, TTask(player, entry.task, "title") .. ": " .. opened .. "/" .. total)
					player:sendTasks()
				end
			end
		end
	end
end

-- al terminar un duelo de cartas de practica (tcgduelnet.lua)
function progressionOnPracticeDuel(player)
	if not player:isOnProgression() then
		return
	end
	for _, entry in ipairs(progressionGetActiveTasks(player)) do
		if entry.task.kind == "duel" then
			completeTask(player, entry.index)
		end
	end
end

-- Julie (npc/scripts/catcher.lua) al saludar: devuelve true si se encarga ella de la conversacion
local MODAL_JULIE = 6110
function progressionOnJulieGreet(player)
	if not player:isOnProgression() then
		return false
	end
	local index, task = progressionGetActiveTask(player)
	if not index then
		return false
	end
	local message
	if task.id == "julie_meet" then
		completeTask(player, index)
		message = T(player, "julie.meet")
	elseif task.id == "julie_rattata" or task.id == "julie_bellsprout" then
		local where = T(player, task.id == "julie_rattata" and "julie.where_rattata" or "julie.where_bellsprout")
		message = T(player, "julie.progress", (task.count or 1) - taskProgress(player, index), task.species[1], where, task.species[1])
	else
		return false
	end
	local window = ModalWindow(MODAL_JULIE, "Julie", message)
	window:addButton(1, T(player, "julie.got_it"))
	window:setDefaultEnterButton(1)
	window:setDefaultEscapeButton(1)
	window:sendToPlayer(player)
	return true
end

function progressionOnTownDiscovered(player)
	if not player:isOnProgression() then
		return
	end
	local index, task = progressionGetActiveTask(player)
	if index and task.kind == "reach" then
		checkTaskDone(player, index)
	end
end

function progressionOnBadge(player, badgeKey)
	tcgCheckBadgePacks(player) -- un sobre de cartas por lider (lib/core/tcgpacks.lua)
	-- en la historia, la escena de victoria y la ventana de la mision ya cuentan la medalla, su bono y el sobre
	if not player:isOnProgression() then
		announceBadgeBonus(player, badgeKey)
	end
	if player.sendNextGym then
		player:sendNextGym()
	end
	if not player:isOnProgression() then
		return
	end
	-- si se ha retado al lider sin terminar las tareas previas (los 15 Geodude...), ganar la medalla
	-- las da por cumplidas, con su recompensa, hasta la tarea del gimnasio incluida
	local badgeIndex
	for index, task in ipairs(progressionTasks) do
		if task.kind == "badge" and task.badge == badgeKey then
			badgeIndex = index
			break
		end
	end
	if not badgeIndex then
		player:sendTasks() -- el tope de nivel ha cambiado
		return
	end
	progressionCompleteThroughBadge(player, badgeIndex)
end

-- completa (con recompensa) las tareas pendientes hasta la del gimnasio badgeIndex incluida
function progressionCompleteThroughBadge(player, badgeIndex)
	-- las opcionales que sigan abiertas antes del gimnasio se cierran sin recompensa
	for index = 1, badgeIndex - 1 do
		local task = progressionTasks[index]
		if task.optional and taskState(player, index) == 1 then
			player:setStorageValue(PROGRESSION_TASK_STATE + index, 2)
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "story.optional_skipped", TTask(player, task, "title")))
		end
	end
	for _ = 1, #progressionTasks do
		local index, task = progressionGetActiveTask(player)
		if not index or index > badgeIndex or task.optional then
			break
		end
		if index < badgeIndex then
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "story.done_by_victory", TTask(player, task, "title")))
		end
		completeTask(player, index)
	end
	player:sendTasks()
end

-- ===================== Capitulo 2: Johto =====================
-- Johto no se une andando a Kanto: se va con Oak ("johto") y se vuelve con Elm ("kanto"). Esta cerrado
-- hasta tener la mision del Profesor Elm; quien llegue de otra forma vuelve a Pueblo Paleta.
JOHTO_AREA = {fromX = 2050, toX = 3360, fromY = 850, toY = 1560}
local JOHTO_TASK = "elm_meet"
local MODAL_OAK, MODAL_ELM = 6111, 6112

local function taskIndexById(id)
	for index, task in ipairs(progressionTasks) do
		if task.id == id then
			return index
		end
	end
	return nil
end

function progressionHasJohto(player)
	if not player:isOnProgression() or player:getGroup():getAccess() then
		return true
	end
	local state = taskState(player, taskIndexById(JOHTO_TASK))
	return state == 1 or state == 2
end

-- true si estaba en Johto sin poder y se le ha devuelto (pokedex.lua: checkTownDiscovery)
function progressionJohtoGate(player)
	local position = player:getPosition()
	if position.x < JOHTO_AREA.fromX or position.x > JOHTO_AREA.toX or position.y < JOHTO_AREA.fromY
			or position.y > JOHTO_AREA.toY or progressionHasJohto(player) then
		return false
	end
	local town = findTown(progressionStartTown)
	if not town then
		return false
	end
	player:teleportTo(town:getTemplePosition())
	town:getTemplePosition():sendMagicEffect(CONST_ME_TELEPORT)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "johto.locked"))
	return true
end

-- viaje con un Profesor: "johto" (Oak) o "kanto" (Elm)
function progressionTravel(player, region)
	if region == "johto" and not progressionHasJohto(player) then
		return false
	end
	local town = findTown(region == "johto" and "new bark" or progressionStartTown)
	if not town then
		return false
	end
	local destination = town:getTemplePosition()
	player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
	player:teleportTo(destination)
	destination:sendMagicEffect(CONST_ME_TELEPORT)
	regionShow(player, region)
	return true
end

-- al saludar a un Profesor con su mision activa: la cumple y la cuenta en una ventana
local function professorMeet(player, taskId, title, textKey, modalId)
	if not player:isOnProgression() then
		return false
	end
	local index, task = progressionGetActiveTask(player)
	if not index or task.id ~= taskId then
		return false
	end
	local message = T(player, textKey, player:getName())
	completeTask(player, index)
	local window = ModalWindow(modalId, title, message)
	window:addButton(1, T(player, "julie.got_it"))
	window:setDefaultEnterButton(1)
	window:setDefaultEscapeButton(1)
	window:sendToPlayer(player)
	return true
end

function progressionOnOakGreet(player)
	return professorMeet(player, "oak_league", "Profesor Oak", "johto.oak_story", MODAL_OAK)
end

function progressionOnElmGreet(player)
	return professorMeet(player, JOHTO_TASK, "Profesor Elm", "johto.elm_story", MODAL_ELM)
end

-- lo que dice Elm al saludarle con una mision de Johto en marcha (nil si no hay ninguna)
function progressionElmText(player)
	if not player:isOnProgression() then
		return nil
	end
	if player:getStorageValue(storageJohtoLeagueDone) > 0 then
		return T(player, "johto.elm_champion", player:getName())
	end
	local index, task = progressionGetActiveTask(player)
	if index and not task.optional and index > taskIndexById(JOHTO_TASK) then
		return T(player, "johto.elm_task", player:getName(), TTask(player, task, "title"), TTask(player, task, "text"))
	end
	return nil
end

-- al entrar: quien gano la Liga antes de existir el capitulo 2 recibe la primera mision
function progressionContinueStory(player)
	-- quien ya habia llegado a Ciudad Fucsia antes de abrirse Veta Vieja o Nacara
	if player:isOnProgression() and taskState(player, taskIndexById("go_fuchsia")) == 2
			and (taskState(player, taskIndexById("veta_enter")) < 1 or taskState(player, taskIndexById("atlan_enter")) < 1) then
		progressionOpenAfter(player, "go_fuchsia")
		player:sendTasks()
	end
	local league, first = taskIndexById("league"), taskIndexById("oak_league")
	if not league or not first or taskState(player, league) ~= 2 then
		return
	end
	local state = taskState(player, first)
	if state ~= 1 and state ~= 2 then
		progressionActivateNext(player, league)
	end
	-- quien ya habia pasado por ahi antes de existir las guaridas recibe tambien esa mision
	local dens = taskIndexById("den_first")
	state = taskState(player, dens)
	if state ~= 1 and state ~= 2 then
		player:setStorageValue(PROGRESSION_TASK_STATE + dens, 1)
		player:setStorageValue(PROGRESSION_TASK_PROGRESS + dens, 0)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "story.optional_task", TTask(player, progressionTasks[dens], "title")))
		player:sendTasks()
	elseif state == 2 then
		-- y quien ya la habia hecho antes de abrirse las Hondas
		progressionOpenAfter(player, "den_first")
		player:sendTasks()
	end
end

-- ===================== Tope de nivel =====================
function progressionGetLevelCap(player)
	if not player:isOnProgression() then
		return nil
	end
	for _, cap in ipairs(progressionLevelCaps) do
		local quest = quests[cap.badge]
		if quest and player:getStorageValue(quest.prizes[1].uid) <= 0 then
			return cap
		end
	end
	return nil
end

function progressionCapExperience(player, exp)
	if not exp or exp <= 0 then
		return exp
	end
	local cap = progressionGetLevelCap(player)
	if not cap then
		return exp
	end
	local room = (getNeededExp(cap.maxLevel + 1) - 1) - player:getExperience()
	if exp >= room then
		local now = os.time()
		if now - player:getStorageValue(PROGRESSION_CAPMSG_STORAGE) >= 300 then
			player:setStorageValue(PROGRESSION_CAPMSG_STORAGE, now)
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "story.cap_reached", cap.maxLevel, TPhrase(player, cap.medal),
				TPhrase(player, cap.leader), TPhrase(player, cap.city)))
		end
		return math.max(0, room)
	end
	return exp
end

-- ===================== Jugador nuevo e intro con Oak =====================
local function findFreeTileNear(player, center, maxRadius)
	for radius = 1, maxRadius do
		for dx = -radius, radius do
			for dy = -radius, radius do
				if math.max(math.abs(dx), math.abs(dy)) == radius then
					local pos = Position(center.x + dx, center.y + dy, center.z)
					local tile = Tile(pos)
					if tile and tile:getGround() and tile:queryAdd(player) == RETURNVALUE_NOERROR then
						return pos
					end
				end
			end
		end
	end
	return nil
end

function progressionSetupNewPlayer(player)
	progressionStart(player)
	local town = findTown(progressionStartTown)
	if town then
		player:setTown(town)
	end
	local destination = findFreeTileNear(player, progressionOakPosition, 3) or (town and town:getTemplePosition())
	if destination then
		player:teleportTo(destination)
		destination:sendMagicEffect(CONST_ME_TELEPORT)
	end
	addEvent(function(playerId)
		local p = Player(playerId)
		if p and progressionNeedsStarter(p) then
			progressionShowOakIntro(p)
		end
	end, 3000, player:getId())
end

function progressionNeedsStarter(player)
	return player:isOnProgression() and player:getStorageValue(PROGRESSION_STARTER_STORAGE) ~= 1
end

-- ventanas: 6101 bienvenida, 6102 la aventura, 6103 eleccion, 6104 confirmacion, 6105 despedida
local MODAL_WELCOME, MODAL_ADVENTURE, MODAL_CHOOSE, MODAL_CONFIRM, MODAL_FAREWELL = 6101, 6102, 6103, 6104, 6105
local BUTTON_OK, BUTTON_CANCEL = 1, 2
local pendingStarter = {}

local function sendModal(player, id, message, buttons, choices)
	local window = ModalWindow(id, "Profesor Oak", message)
	for _, button in ipairs(buttons) do
		window:addButton(button[1], button[2])
	end
	for _, choice in ipairs(choices or {}) do
		window:addChoice(choice[1], choice[2])
	end
	window:setDefaultEnterButton(buttons[1][1])
	window:setDefaultEscapeButton(buttons[#buttons][1])
	window:sendToPlayer(player)
end

-- escena de la intro en el cliente (game_intro): textos e iniciales los manda el servidor
-- formato: show|textoBienvenida|textoAventura|nombre;tipos;texto|nombre;tipos;texto...
function progressionShowOakIntro(player)
	if progressionIntroScene then
		local parts = {"show", T(player, "intro.welcome"), T(player, "intro.adventure")}
		for _, starter in ipairs(progressionStarters) do
			parts[#parts + 1] = starter.name .. ";" .. starter.types .. ";" .. starter.text -- los traduce el cliente
		end
		player:sendExtendedOpcode(OPCODE_INTRO, table.concat(parts, "|"))
		return
	end
	sendModal(player, MODAL_WELCOME,
		"Hola! Bienvenido al mundo de los Pokemon.\nMe llamo Oak, pero todos me llaman el Profesor Pokemon.\n\n" ..
		"Este mundo esta lleno de criaturas llamadas Pokemon.\nAlgunos las tienen de companeras, otros combaten con ellas...\ny yo me dedico a estudiarlas.",
		{{BUTTON_OK, "Continuar"}})
end

local function showAdventure(player)
	sendModal(player, MODAL_ADVENTURE,
		"Hoy empieza tu aventura. Tu objetivo: recorrer Kanto\nciudad a ciudad, vencer a los Lideres de Gimnasio\ny ganar sus medallas.\n\n" ..
		"Pero no puedes ir solo: la hierba alta esta llena\nde Pokemon salvajes. Tengo cuatro Pokemon conmigo.\nElige a tu companero.",
		{{BUTTON_OK, "Elegir Pokemon"}})
end

local function showChoose(player)
	local choices = {}
	for i, starter in ipairs(progressionStarters) do
		choices[#choices + 1] = {i, starter.name .. "  -  " .. starter.types}
	end
	sendModal(player, MODAL_CHOOSE, "Cual sera tu primer Pokemon?\nSeleccionalo y pulsa Elegir.",
		{{BUTTON_OK, "Elegir"}, {BUTTON_CANCEL, "Mas tarde"}}, choices)
end

local function showConfirm(player, index)
	local starter = progressionStarters[index]
	pendingStarter[player:getId()] = index
	sendModal(player, MODAL_CONFIRM, "Asi que eliges a " .. starter.name .. ", de tipo " .. starter.types .. ".\n" ..
		starter.text .. "\n\nSeguro que quieres a " .. starter.name .. "?",
		{{BUTTON_OK, "Si, lo quiero"}, {BUTTON_CANCEL, "Mejor otro"}})
end

local giveStarter

-- respuestas de la escena del cliente: "progressionintro elegir <n>" y "progressionintro aspecto"
function progressionIntroCommand(player, param)
	local command, arg = (param or ""):match("^(%S+)%s*(%S*)")
	if command == "elegir" then
		local index = tonumber(arg)
		if index and progressionStarters[index] and progressionNeedsStarter(player) then
			giveStarter(player, index)
		end
	elseif command == "aspecto" then
		player:sendOutfitWindow()
	elseif command == "abrir" and progressionNeedsStarter(player) then
		progressionShowOakIntro(player)
	end
end

giveStarter = function(player, index)
	local starter = progressionStarters[index]
	if not starter or not progressionNeedsStarter(player) then
		return false
	end
	local name = starter.name
	local monsterType = MonsterType(name)
	if not monsterType then
		print("WARNING! Progression: starter " .. name .. " no existe.")
		return false
	end
	local maxHealth = math.floor(monsterType:getMaxHealth() * statusGainFormula(player:getLevel(), 0, 0, 0) * getPokemonShinyStatMultiplier(name))
	if not player:getSlotItem(CONST_SLOT_BACKPACK) then
		player:addItem(1988, 1, false, CONST_SLOT_BACKPACK)
	end
	player:checkPokemonBelt()
	local container = player:getPokemonBelt() or player:getSlotItem(CONST_SLOT_BACKPACK)
	local ball = container and container:addItem(26661, 1)
	if not ball then
		print("WARNING! Player " .. player:getName() .. " without initial pokeball.")
		return false
	end
	ball:setSpecialAttribute("pokeName", name)
	ball:setSpecialAttribute("pokeBoost", 0)
	ball:setSpecialAttribute("pokeMaxHealth", maxHealth)
	ball:setSpecialAttribute("pokeHealth", maxHealth)
	ball:setSpecialAttribute("pokeLove", 0)
	-- marca del inicial: se queda en la ball aunque evolucione; no se puede vender en el mercado (pokemarket.lua)
	ball:setSpecialAttribute("pokeStarter", 1)
	for _, item in ipairs(progressionStarterItems) do
		player:addItem(item.id, item.count)
	end
	player:setStorageValue(PROGRESSION_STARTER_STORAGE, 1)
	-- cuenta como capturado en la Pokedex
	local caught = baseStorageCatches + monsterType:getNumber()
	if player:getStorageValue(caught) < 1 then
		player:setStorageValue(caught, 1)
	end
	-- Oak da tambien el archivador de cartas (lib/core/tcgcards.lua)
	player:ensureTcgBinder()
	tcgOnCatch(player, monsterType:getNumber())
	player:getPosition():sendMagicEffect(CONST_ME_MAGIC_GREEN)
	if player.refreshPokemonBar then
		player:refreshPokemonBar({}, {})
	end
	-- la primera tarea (hablar con Oak) queda hecha
	if taskState(player, 1) == 1 then
		completeTask(player, 1)
	end
	local farewell = T(player, "intro.farewell", name)
	if progressionIntroScene then
		player:sendExtendedOpcode(OPCODE_INTRO, "done|" .. name .. "|" .. farewell)
		return true
	end
	sendModal(player, MODAL_FAREWELL, name .. " parece muy contento de ir contigo!\n\n" ..
		"Te doy tambien Poke Balls y pociones. Para capturar\nun Pokemon salvaje, debilitalo y lanzale una Poke Ball.\n\n" ..
		"Tus objetivos estan en el panel de Tareas (barra superior).\nPrimera parada: Ciudad Verde, al norte por la Ruta 1.\n\n" ..
		"Ah, una ultima cosa: como te ves? Elige tu aspecto.",
		{{BUTTON_OK, "Elegir aspecto"}})
	return true
end

function progressionOnModalWindow(player, modalWindowId, buttonId, choiceId)
	if modalWindowId < MODAL_WELCOME or modalWindowId > MODAL_FAREWELL then
		return false
	end
	if modalWindowId == MODAL_FAREWELL then
		-- al acabar la intro, el jugador elige su aspecto (antes salia a la vez que Oak)
		player:sendOutfitWindow()
		return true
	end
	if not progressionNeedsStarter(player) then
		return true
	end
	if modalWindowId == MODAL_WELCOME then
		showAdventure(player)
	elseif modalWindowId == MODAL_ADVENTURE then
		showChoose(player)
	elseif modalWindowId == MODAL_CHOOSE then
		if buttonId == BUTTON_OK and progressionStarters[choiceId] then
			showConfirm(player, choiceId)
		elseif buttonId == BUTTON_OK then
			showChoose(player)
		else
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "oak.talk_later"))
		end
	elseif modalWindowId == MODAL_CONFIRM then
		local index = pendingStarter[player:getId()]
		pendingStarter[player:getId()] = nil
		if buttonId == BUTTON_OK and index then
			giveStarter(player, index)
		else
			showChoose(player)
		end
	end
	return true
end

-- ===================== Siguiente gimnasio en el mapa =====================
-- Opcode 75: "x:y:z:lider:ciudad:medalla:tipo" del primer gimnasio sin medalla ("" si no queda ninguno).
OPCODE_NEXT_GYM = 75
local gymPositions

local function loadGymPositions()
	gymPositions = {}
	local file = io.open("data/world/map-spawn.xml", "r")
	if not file then
		return
	end
	local wanted = {}
	for _, gym in ipairs(progressionGyms) do
		wanted[gym.npc:lower()] = true
	end
	local cx, cy, cz = 0, 0, 7
	for line in file:lines() do
		local sx, sy, sz = line:match('<spawn%s+centerx="(%d+)"%s+centery="(%d+)"%s+centerz="(%d+)"')
		if sx then
			cx, cy, cz = tonumber(sx), tonumber(sy), tonumber(sz)
		end
		local name, x, y = line:match('<npc%s+name="([^"]+)"%s+x="(%-?%d+)"%s+y="(%-?%d+)"')
		if name and wanted[name:lower()] and not gymPositions[name:lower()] then
			gymPositions[name:lower()] = Position(cx + tonumber(x), cy + tonumber(y), cz)
		end
	end
	file:close()
end

function progressionGetNextGym(player)
	for _, gym in ipairs(progressionGyms) do
		if not hasBadge(player, gym.badge) then
			return gym
		end
	end
	return nil
end

function Player.sendNextGym(self)
	if not gymPositions then
		loadGymPositions()
	end
	local gym = progressionGetNextGym(self)
	local pos = gym and gymPositions[gym.npc:lower()]
	if not pos then
		self:sendExtendedOpcode(OPCODE_NEXT_GYM, "")
		return
	end
	self:sendExtendedOpcode(OPCODE_NEXT_GYM, table.concat({pos.x, pos.y, pos.z, mapText(TPhrase(self, gym.leader)),
		mapText(TPhrase(self, gym.city)), mapText(TPhrase(self, gym.medal)), mapText(TPhrase(self, gym.type))}, ":"))
end

