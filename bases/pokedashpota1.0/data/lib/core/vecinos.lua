-- Vecinos de las siete ciudades que no salen en la historia: uno en cada Centro Pokemon, con un encargo.
-- El encargo se abre al hablar con el. Al acabar los siete, premio extra (neighbours_all). Textos:
-- data/lang/vecinos.lua. Misiones: las "neighbour_" de lib/core/progression.lua.
neighbours = {
	{key = "eirian", name = "Nela", pos = Position(308, 1307, 7)},
	{key = "natturu", name = "Aurora", pos = Position(701, 2009, 7)},
	{key = "snow", name = "Yago", pos = Position(1433, 1602, 6)},
	{key = "lunna", name = "Fermin", pos = Position(381, 1661, 7)},
	{key = "eternia", name = "Anselmo", pos = Position(379, 922, 7)},
	{key = "nostrus", name = "Ramiro", pos = Position(1859, 2156, 7)},
	{key = "arcania", name = "Irene", pos = Position(1496, 946, 7)},
}

function neighboursDone(player)
	local done = 0
	for _, neighbour in ipairs(neighbours) do
		if progressionIsTaskDone(player, "neighbour_" .. neighbour.key) then
			done = done + 1
		end
	end
	return done
end

-- lo que dice el vecino; la primera vez, abre su encargo
function neighbourText(player, npcName)
	for _, neighbour in ipairs(neighbours) do
		if neighbour.name == npcName then
			local id = "neighbour_" .. neighbour.key
			if not player:isOnProgression() or progressionIsTaskDone(player, id) then
				return T(player, "neighbour." .. neighbour.key .. "_done")
			end
			local first = progressionOpenTask(player, id)
			progressionOpenTask(player, "neighbours_all")
			player:sendTasks()
			return T(player, "neighbour." .. neighbour.key .. (first and "_start" or "_doing"))
		end
	end
	return ""
end

-- al descubrir una de esas ciudades (pokedex.lua): aviso de que alguien busca ayuda
function neighboursOnTown(player, townName)
	for _, neighbour in ipairs(neighbours) do
		if townName:lower():find(neighbour.key, 1, true) and player:isOnProgression()
			and not progressionIsTaskDone(player, "neighbour_" .. neighbour.key) then
			player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, T(player, "neighbour.hint", neighbour.name, TTown(player, townName)))
		end
	end
end

function neighboursBuild()
	local placed = 0
	for _, neighbour in ipairs(neighbours) do
		local npc = Game.createNpc(neighbour.name, neighbour.pos)
		if npc then
			if npc.setMasterPos then
				npc:setMasterPos(neighbour.pos)
			end
			placed = placed + 1
		end
	end
	print(">> Vecinos con encargo: " .. placed .. " de " .. #neighbours)
end
