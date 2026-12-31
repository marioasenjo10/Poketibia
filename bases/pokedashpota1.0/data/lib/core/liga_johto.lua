-- Liga de Johto (Ciudad Endrino): la puerta en la montana, las cinco salas y el premio.
-- Las salas no estan en el mapa: se construyen al arrancar, lejos de todo. Cada una es un dibujo de una pieza de 17x14 casillas
-- con suelo (se pisa) y muro (no se pisa); los dibujos estan en tools/visual/salas.zip (ligaj.py).
-- Combates: npc/scripts/johto_alto.lua | portero: npc/scripts/johto_doorman.lua
JOHTO_LEAGUE = {
	exit = Position(3130, 927, 7), -- explanada de la puerta, al noroeste de Ciudad Endrino
	first = {x = 5000, y = 6400, z = 7, step = 40}, -- esquina de la primera sala y distancia entre salas
	width = 17, height = 14,
	floorArea = {x0 = 2, y0 = 3, x1 = 14, y1 = 11}, -- lo que se pisa, contando desde la esquina
	leader = {8, 4}, arrival = {8, 8},
	cooldown = 7 * 24 * 3600,
	firstWinMoney = 800000,
	rooms = {
		{npc = "Will", floor = 8916, wall = 15113},
		{npc = "Koga Johto", floor = 8917, wall = 15114},
		{npc = "Bruno Johto", floor = 8423, wall = 15115},
		{npc = "Karen", floor = 8425, wall = 10164},
		{npc = "Lance Johto", floor = 8427, wall = 9759},
	},
	-- la puerta (no se pisa) y la explanada, con dos pebeteros
	gate = {x = 3127, y = 921, w = 7, h = 3, ground = 9760, rock = 6565},
	plaza = {x = 3127, y = 924, w = 7, h = 4, ground = 8428, items = {{26124, 3127, 924}, {26124, 3133, 924}}},
}

local function corner(room)
	return JOHTO_LEAGUE.first.x + (room - 1) * JOHTO_LEAGUE.first.step, JOHTO_LEAGUE.first.y, JOHTO_LEAGUE.first.z
end

-- casilla a la que se llega en esa sala (nil si no existe)
function johtoLeagueArrival(room)
	if not JOHTO_LEAGUE.rooms[room] then
		return nil
	end
	local x, y, z = corner(room)
	return Position(x + JOHTO_LEAGUE.arrival[1], y + JOHTO_LEAGUE.arrival[2], z)
end

local function setGround(x, y, z, id)
	local position = Position(x, y, z)
	local tile = Tile(position)
	if not tile then
		Game.createTile(position)
	else
		for _, item in ipairs(tile:getItems() or {}) do
			item:remove()
		end
		if tile:getGround() then
			tile:getGround():remove()
		end
	end
	Game.createItem(id, 1, position)
end

-- al arrancar (globalevents/scripts/startup.lua)
function johtoLeagueBuild()
	local league = JOHTO_LEAGUE
	for _, area in ipairs({league.gate, league.plaza}) do
		for x = area.x, area.x + area.w - 1 do
			for y = area.y, area.y + area.h - 1 do
				setGround(x, y, 7, area.ground)
			end
		end
		for _, item in ipairs(area.items or {}) do
			Game.createItem(item[1], 1, Position(item[2], item[3], 7))
		end
	end
	-- el suelo de montana se dibuja una casilla arriba y a la izquierda: al quitar el de la puerta queda un hueco en ese borde
	for x = league.gate.x - 1, league.gate.x + league.gate.w - 2 do
		for y = league.gate.y - 1, league.gate.y + league.gate.h - 2 do
			if x < league.gate.x or y < league.gate.y then
				Game.createItem(league.gate.rock, 1, Position(x, y, 7))
			end
		end
	end
	local walk = league.floorArea
	for index, room in ipairs(league.rooms) do
		local x0, y0, z = corner(index)
		for dx = 0, league.width - 1 do
			for dy = 0, league.height - 1 do
				local inside = dx >= walk.x0 and dx <= walk.x1 and dy >= walk.y0 and dy <= walk.y1
				setGround(x0 + dx, y0 + dy, z, inside and room.floor or room.wall)
			end
		end
		local position = Position(x0 + league.leader[1], y0 + league.leader[2], z)
		local npc = Game.createNpc(room.npc, position)
		if not npc then
			print("[Liga de Johto] No se ha podido colocar a " .. room.npc)
		else
			if npc.setMasterPos then
				npc:setMasterPos(position)
			end
			npc:setDirection(DIRECTION_SOUTH)
		end
	end
	print(">> Liga de Johto: " .. #league.rooms .. " salas")
end

-- segundos que faltan para poder repetir (0 = ya). Perder no gasta nada
function johtoLeagueWait(player)
	local last = math.max(0, player:getStorageValue(storageJohtoLeagueWinTime))
	return math.max(0, last + JOHTO_LEAGUE.cooldown - os.time())
end

-- al ganar al campeon: la primera vez, premio grande y tarea de la historia; cada semana, premio semanal
function johtoLeagueWin(player, key)
	player:setStorageValue(storageJohtoLeagueWinTime, os.time())
	player:sendExtendedOpcode(OPCODE_GYM_FIGHT, "win|" .. key .. "|0")
	local prize = quests.johtoLeague.prizes[1].uid
	local firstWin = player:getStorageValue(prize) <= 0
	if firstWin then
		player:giveQuestPrize(prize)
		player:addMoney(JOHTO_LEAGUE.firstWinMoney)
		player:sendTextMessage(MESSAGE_INFO_DESCR, T(player, "league.johto_first_money"))
		progressionOnBadge(player, "johtoLeague")
	end
	giveWeeklyReward(player, 150, TPhrase(player, "Liga de Johto"))
	i18nBroadcast(firstWin and "league.johto_new" or "league.johto_again", player:getName())
end
