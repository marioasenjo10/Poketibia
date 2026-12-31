-- Pruebas de la progresion nueva (solo GM):
--   /progreso estado      -> tarea activa y tope de nivel
--   /progreso saltar      -> completa la tarea activa (da su recompensa)
--   /progreso reiniciar   -> vuelve a empezar la intro (no quita Pokemon ni objetos)
--   /progreso ir misty    -> salta a esa tarea (anteriores hechas, medallas previas puestas)
--   /progreso tareas      -> lista de ids de tareas
--   /progreso nivel 30    -> sube al nivel indicado (respeta el tope de la historia; no baja)
--   /progreso orbe shiny charmeleon -> orbe de evolucion shiny con ese destino
--   /progreso guarida gengar -> a la entrada de esa guarida (nombre o numero de guaridaList; pruebas)
--   /progreso a 1010 1268 5 -> a esa casilla (sin estar en combate)
--   /progreso invasion rattata -> lanza esa invasion (rattata o aquatica)
--   /progreso reto        -> a la entrada del reto de grupo; reto vida 40 = legendario al 40 %; reto semana = otra vez con premio
--   /progreso espera      -> quita la espera de las guaridas
--   /progreso sin profesion -> deja la profesion (para probar precios)
--   /progreso ligajohto 3 -> entra en esa sala de la Liga de Johto
--   /progreso liga        -> quita la espera de 20 horas para volver a intentar la Liga
--   /progreso escena vs [misty] -> ver las escenas del gimnasio sin combatir (vs, win o revancha; brock si no se dice)
-- Tambien lo pueden usar las cuentas de prueba de TEST_ACCOUNTS, aunque no sean GM.
-- isTestAccount: data/lib/core/testaccounts.lua

function onSay(player, words, param)
	if not player:getGroup():getAccess() and not isTestAccount(player) then
		return true
	end
	param = (param or ""):lower()
	local jumpId = param:match("^ir%s+(%S+)$")
	if jumpId then
		if progressionJumpTo(player, jumpId) then
			player:sendTextMessage(MESSAGE_INFO_DESCR, "Progresion: ahora en la tarea " .. jumpId .. ". Si cambia el tope de nivel, ajusta el nivel con /setlevel.")
		else
			player:sendTextMessage(MESSAGE_INFO_DESCR, "No existe la tarea '" .. jumpId .. "'. Di /progreso tareas para ver la lista.")
		end
	elseif param:match("^reto") then
		local what, value = param:match("^reto%s+(%a+)%s*(%d*)$")
		retoTest(player, what, tonumber(value))
	elseif param:match("^guarida") then
		-- entrada de una guarida (lib/core/guaridas.lua)
		if player:isPzLocked() then
			player:sendTextMessage(MESSAGE_INFO_DESCR, "En combate no. Espera a que se quite.")
		else
			if hasSummons(player) then
				doRemoveSummon(player:getId())
			end
			local which = param:match("^guarida%s+(%S+)") or "1"
			local guarida = guaridaList[tonumber(which) or 1] or guaridaList[1]
			for _, entry in ipairs(guaridaList) do
				if entry.name:lower() == which then
					guarida = entry
				end
			end
			player:teleportTo(GUARIDA_SITES[guarida.name].front)
			player:sendTextMessage(MESSAGE_INFO_DESCR, "Entrada de la guarida de " .. guarida.name .. ".")
		end
	elseif param:match("^a%s+%d+%D+%d+%D+%d+$") then
		-- a una casilla cualquiera, para revisar el mapa
		local x, y, z = param:match("^a%s+(%d+)%D+(%d+)%D+(%d+)$")
		local position = Position(tonumber(x), tonumber(y), tonumber(z))
		if player:isPzLocked() then
			player:sendTextMessage(MESSAGE_INFO_DESCR, "En combate no. Espera a que se quite.")
		elseif not Tile(position) or not Tile(position):getGround() then
			player:sendTextMessage(MESSAGE_INFO_DESCR, "Ahi no hay suelo.")
		else
			if hasSummons(player) then
				doRemoveSummon(player:getId())
			end
			player:teleportTo(position)
		end
	elseif param:match("^invasion%s+.+$") then
		-- lanza una invasion de data/raids/raids.xml sin esperar a que toque
		local wanted = param:match("^invasion%s+(.+)$")
		local names = {rattata = "Rattata", aquatica = "Aquatica"}
		if names[wanted] then
			Game.startRaid(names[wanted])
		else
			player:sendTextMessage(MESSAGE_INFO_DESCR, "Invasiones de prueba: rattata o aquatica.")
		end
	elseif param:match("^nivel%s+(%d+)$") then
		local level = math.min(tonumber(param:match("^nivel%s+(%d+)$")), 200)
		local missing = getNeededExp(level) - player:getExperience()
		if missing > 0 then
			player:addExperience(missing, false)
		end
		player:sendTextMessage(MESSAGE_INFO_DESCR, "Nivel actual: " .. player:getLevel() ..
			(player:getLevel() < level and " (lo limita el tope de nivel de la historia)" or ""))
	elseif param:match("^escena%s+%a+%s*%a*$") then
		local which, leader = param:match("^escena%s+(%a+)%s*(%a*)$")
		local teams = {brock = "Geodude,Onix", misty = "Shiny Staryu,Golduck,Quagsire,Starmie",
			falkner = "Noctowl,Xatu,Fearow,Skarmory,Shiny Pidgeot",
			bugsy = "Ariados,Yanmega,Pinsir,Heracross,Shiny Scizor",
			whitney = "Girafarig,Wigglytuff,Granbull,Ursaring,Shiny Miltank",
			morty = "Dusclops,Banette,Mismagius,Drifblim,Shiny Gengar",
			chuck = "Primeape,Breloom,Hariyama,Machamp,Shiny Poliwrath",
			jasmine = "Magnezone,Bastiodon,Aggron,Metagross,Shiny Steelix",
			pryce = "Dewgong,Cloyster,Weavile,Mamoswine,Shiny Lapras",
			clair = "Altaria,Flygon,Salamence,Dragonite,Shiny Kingdra",
			will = "Slowbro,Jynx,Gallade,Gardevoir,Shiny Alakazam",
			kogaj = "Venomoth,Muk,Toxicroak,Crobat,Shiny Weezing",
			brunoj = "Hitmonlee,Hitmonchan,Medicham,Lucario,Shiny Machamp",
			karen = "Umbreon,Honchkrow,Absol,Houndoom,Shiny Tyranitar",
			lancej = "Gyarados,Aerodactyl,Charizard,Garchomp,Kingdra,Shiny Dragonite"}
		leader = teams[leader] and leader or "brock"
		local message = {vs = "vs|" .. leader .. "|8|" .. teams[leader] .. "|Squirtle,Oddish,Sunkern,Geodude",
			win = "win|" .. leader .. "|1", revancha = "win|" .. leader .. "|0"}
		if message[which] then
			player:sendExtendedOpcode(OPCODE_GYM_FIGHT, message[which])
		end
	elseif param:match("^orbe%s+(.+)$") then
		-- orbe de evolucion shiny con destino (lib/core/shinyevolution.lua): /progreso orbe shiny charmeleon
		local wanted = param:match("^orbe%s+(.+)$")
		local entry
		for target, e in pairs(shinyEvoByTarget or {}) do
			if target:lower() == wanted or target:lower() == "shiny " .. wanted then
				entry = e
				break
			end
		end
		if not entry then
			player:sendTextMessage(MESSAGE_INFO_DESCR, "Ningun shiny evoluciona a '" .. wanted .. "'.")
		else
			local orb = player:addItem(entry.id, 1)
			if orb then
				player:sendTextMessage(MESSAGE_INFO_DESCR, "Orbe " .. SHINY_ORB_NAMES[entry.orb] .. " para " .. entry.target .. ".")
			end
		end
	elseif param == "espera" then
		guaridaClearWait(player)
		player:sendTextMessage(MESSAGE_INFO_DESCR, "Ya puedes volver a entrar en una guarida.")
	elseif param == "sin profesion" then
		player:setVocation(0)
		player:sendTextMessage(MESSAGE_INFO_DESCR, "Sin profesion.")
	elseif param:match("^ligajohto%s*(%d*)$") then
		-- entra en la Liga de Johto por la sala que se diga (1 a 5), sin medallas ni espera
		local arrival = johtoLeagueArrival(tonumber(param:match("(%d+)$")) or 1)
		if arrival then
			player:setStorageValue(storageJohtoLeagueWinTime, 0)
			player:teleportTo(arrival)
			player:setOnLeague()
		end
	elseif param == "liga" then
		player:setStorageValue(storageLeagueWinTime, 0)
		player:setStorageValue(storageJohtoLeagueWinTime, 0)
		player:sendTextMessage(MESSAGE_INFO_DESCR, "Ya puedes volver a intentar la Liga.")
	elseif param == "tareas" then
		player:showTextDialog(2263, "Tareas de la historia (para /progreso ir <id>):\n\n" .. table.concat(progressionTaskIds(), "\n"))
	elseif param == "reiniciar" then
		progressionSetupNewPlayer(player)
		player:sendTextMessage(MESSAGE_INFO_DESCR, "Progresion reiniciada.")
	elseif param == "saltar" then
		local index, task = progressionGetActiveTask(player)
		if not index then
			player:sendTextMessage(MESSAGE_INFO_DESCR, "No hay tarea activa.")
		else
			player:setStorageValue(PROGRESSION_TASK_PROGRESS + index, task.count or 1)
			if task.kind == "talk" then
				player:setStorageValue(PROGRESSION_STARTER_STORAGE, 1)
			end
			progressionForceComplete(player, index)
		end
	else
		local index, task = progressionGetActiveTask(player)
		local cap = progressionGetLevelCap(player)
		player:sendTextMessage(MESSAGE_INFO_DESCR, "Progresion: " .. (player:isOnProgression() and "si" or "no") ..
			" | tarea: " .. (task and (index .. " " .. task.id) or "ninguna") ..
			" | tope: " .. (cap and cap.maxLevel or "sin tope"))
	end
	return false
end
