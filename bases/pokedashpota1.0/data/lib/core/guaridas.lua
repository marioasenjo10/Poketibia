-- Guaridas: zonas de caza individuales para los Pokemon fuertes.
--
-- * Un portal por especie. Al entrar se reserva una sala libre de su tematica: una persona por sala.
-- * La sala es reutilizable: los Pokemon se crean al entrar y se quitan al quedar libre.
-- * Se sale por el portal de la sala. Tambien al acabar el tiempo, morir o desconectarse.
-- * Portal: movements/scripts/guarida.lua (actionid). Reloj: globalevents/scripts/guaridas.lua.
--
-- Para anadir salas: dibujarlas en el mapa, separadas para que desde una no se vea otra, y apuntarlas en
-- guaridaRooms. Para anadir una especie: un portal con su actionid y una entrada en guaridaList.

guaridaSettings = {
	duration = 60 * 60,      -- tiempo maximo por entrada
	cooldown = 0,            -- espera para volver a entrar. PRUEBAS: lo acordado son 60
	warnings = {10 * 60, 60},
	exitActionId = 47101,    -- portal de salida de las salas
}

-- salas por tematica. box: rectangulo del suelo {x1, y1, x2, y2}
guaridaRooms = {
	oscura = {
		{z = 10, box = {484, 158, 556, 208}, arrive = {520, 206}, spawns = {
			{489, 167}, {555, 178}, {511, 207}, {524, 160}, {539, 201}, {492, 191},
			{508, 171}, {542, 164}, {539, 184}, {523, 197}, {507, 193}, {485, 180},
			{531, 171}, {498, 179}, {511, 159}, {500, 202}, {500, 163}, {547, 192},
			{529, 206}, {545, 174}, {519, 169}, {532, 192}, {533, 162}, {551, 167},
			{548, 183}, {500, 188}, {496, 171}, {514, 197}, {492, 183}, {498, 195},
			{507, 201}, {530, 199}, {538, 170}, {539, 193}, {485, 173}, {539, 177},
			{507, 164}, {526, 167}, {502, 169}, {513, 167}, {518, 159}, {551, 173},
			{504, 206}, {543, 197}, {491, 173}, {494, 165}, {503, 197}, {534, 203},
			{535, 197}, {501, 174}, {543, 169}, {544, 179}, {549, 178}, {488, 186},
			{495, 187}, {534, 167}, {536, 188}, {550, 188}, {498, 167}, {502, 192}}},
		{z = 10, box = {582, 156, 655, 206}, arrive = {619, 204}, spawns = {
			{632, 157}, {584, 191}, {630, 204}, {601, 164}, {651, 181}, {608, 194},
			{647, 199}, {618, 167}, {597, 180}, {636, 173}, {595, 198}, {636, 192},
			{621, 195}, {612, 157}, {586, 180}, {641, 163}, {654, 191}, {641, 183},
			{622, 157}, {628, 167}, {608, 171}, {594, 171}, {600, 189}, {646, 171},
			{638, 201}, {610, 202}, {645, 191}, {629, 196}, {592, 191}, {601, 173},
			{610, 164}, {634, 164}, {642, 176}, {588, 186}, {601, 196}, {617, 161},
			{627, 161}, {589, 196}, {591, 176}, {641, 196}, {648, 186}, {605, 160},
			{640, 169}, {592, 182}, {613, 169}, {623, 168}, {634, 197}, {640, 188},
			{583, 186}, {597, 193}, {598, 168}, {604, 168}, {632, 170}, {637, 160},
			{646, 181}, {649, 194}, {653, 186}, {596, 175}, {599, 184}, {599, 200}}},
	},
}

-- una entrada por especie; entryActionId es el del portal que lleva a ella.
-- PRUEBAS: precio 0; el propuesto para Gengar es 5000
-- alive: cuantos hay a la vez; respawn: segundos desde que muere uno hasta que vuelve (cada uno cuenta aparte).
-- 60 porque la idea es matar de 8 en 8 y 12 se quedaba muy corto (Mario, 1/12)
guaridaList = {
	{name = "Gengar", theme = "oscura", entryActionId = 47100, price = 0, rooms = 2, alive = 60, respawn = 30},
}

-- toda la zona del mapa donde estan las guaridas y la sala de espera de las pruebas
local AREA = {x1 = 405, y1 = 135, x2 = 675, y2 = 230}

-- datos que no son del personaje: donde volver y hasta cuando espera
local STORAGE_WAIT, STORAGE_X, STORAGE_Y, STORAGE_Z = 5200001, 5200002, 5200003, 5200004

guaridaBusy = guaridaBusy or {}   -- [sala] = {guid, name, guarida, expires, nextSpawn, warned}

function guaridaInArea(position)
	return position.x >= AREA.x1 and position.x <= AREA.x2 and position.y >= AREA.y1 and position.y <= AREA.y2
end

local function roomKey(theme, index)
	return theme .. ":" .. index
end

local function roomByKey(key)
	local theme, index = key:match("^(.-):(%d+)$")
	return guaridaRooms[theme][tonumber(index)]
end

local function inRoom(room, position)
	local box = room.box
	return position.z == room.z and position.x >= box[1] and position.x <= box[3] and position.y >= box[2] and position.y <= box[4]
end

local function roomCreatures(room, onlyPlayers)
	local box = room.box
	local cx, cy = math.floor((box[1] + box[3]) / 2), math.floor((box[2] + box[4]) / 2)
	local rx, ry = math.ceil((box[3] - box[1]) / 2) + 1, math.ceil((box[4] - box[2]) / 2) + 1
	return Game.getSpectators(Position(cx, cy, room.z), false, onlyPlayers or false, rx, rx, ry, ry)
end

-- Pokemon salvajes de la sala (los invocados por un jugador no cuentan)
local function wildInRoom(room)
	local list = {}
	for _, creature in ipairs(roomCreatures(room)) do
		if creature:isMonster() and not creature:getMaster() and inRoom(room, creature:getPosition()) then
			list[#list + 1] = creature
		end
	end
	return list
end

local function clearRoom(room)
	for _, creature in ipairs(wildInRoom(room)) do
		creature:remove()
	end
end

local function createAt(room, guarida, spot)
	local name = guarida.name
	-- shiny con la misma probabilidad que fuera (events/scripts/monster.lua no lo tira en los creados por script)
	-- con un Catcher en la sala, algo mas (professions.lua)
	local chance = shinyChance
	for _, player in ipairs(roomCreatures(room, true)) do
		if hasProfession(player, "Catcher") then
			chance = math.max(chance, catcherShinyChanceOf(player))
		end
	end
	if rollShiny(chance) then
		local monsterType = MonsterType(name)
		if monsterType and monsterType:hasShiny() > 0 and MonsterType("Shiny " .. name) then
			name = "Shiny " .. name
		end
	end
	return Game.createMonster(name, Position(spot[1], spot[2], room.z), false, true, 0, 0)
end

-- al entrar: repartidos por toda la sala, cada uno en un punto distinto
local function fillRoom(room, guarida)
	local spots = {}
	for i, spot in ipairs(room.spawns) do
		spots[i] = spot
	end
	for i = 1, math.min(guarida.alive, #spots) do
		local j = math.random(i, #spots)
		spots[i], spots[j] = spots[j], spots[i]
		createAt(room, guarida, spots[i])
	end
end

-- reaparicion: lejos de la vista del cazador (al otro lado del circuito) y donde no haya ya otro cerca
local function spawnOne(room, guarida, hunter)
	local wild = wildInRoom(room)
	local best, hidden = {}, {}
	local far, farDistance = nil, -1
	for _, spot in ipairs(room.spawns) do
		local dx, dy = math.abs(spot[1] - hunter.x), math.abs(spot[2] - hunter.y)
		if dx + dy > farDistance then
			far, farDistance = spot, dx + dy
		end
		if dx >= 12 or dy >= 10 then
			hidden[#hidden + 1] = spot
			local alone = true
			for _, creature in ipairs(wild) do
				local position = creature:getPosition()
				if math.abs(position.x - spot[1]) < 5 and math.abs(position.y - spot[2]) < 5 then
					alone = false
					break
				end
			end
			if alone then
				best[#best + 1] = spot
			end
		end
	end
	local options = #best > 0 and best or hidden
	return createAt(room, guarida, #options > 0 and options[math.random(#options)] or far)
end

local function recallPokemon(player)
	if hasSummons(player) then
		doRemoveSummon(player:getId())
	end
end

local function returnPosition(player)
	local x, y, z = player:getStorageValue(STORAGE_X), player:getStorageValue(STORAGE_Y), player:getStorageValue(STORAGE_Z)
	if x > 0 and y > 0 and z >= 0 then
		return Position(x, y, z)
	end
	return player:getTown():getTemplePosition()
end

local function sendOut(player)
	-- volando o montado se acaba aqui: fuera de la sala no hay suelo
	if player:getStorageValue(storageFly) == 1 or player:getStorageValue(storageRide) == 1 then
		player:removeCondition(CONDITION_OUTFIT)
		player:changeSpeed(player:getBaseSpeed() - player:getSpeed())
		player:setStorageValue(storageFly, -1)
		player:setStorageValue(storageRide, -1)
	end
	recallPokemon(player)
	player:teleportTo(returnPosition(player))
	player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
end

-- deja libre la sala de un jugador y empieza su espera
local function release(key)
	local busy = guaridaBusy[key]
	if not busy then
		return
	end
	guaridaBusy[key] = nil
	clearRoom(roomByKey(key))
	local player = Player(busy.name)
	if player then
		player:setStorageValue(STORAGE_WAIT, os.time() + guaridaSettings.cooldown)
	end
end

local function keyOf(player)
	for key, busy in pairs(guaridaBusy) do
		if busy.guid == player:getGuid() then
			return key
		end
	end
end

-- salir a peticion o a la fuerza; message explica por que
function guaridaLeave(player, message)
	local key = keyOf(player)
	sendOut(player)
	if key then
		release(key)
	end
	if message then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, message)
	end
end

local function minutes(seconds, player)
	if seconds >= 120 then
		return T(player, "den.minutes", math.floor(seconds / 60))
	elseif seconds >= 60 then
		return T(player, "den.one_minute")
	end
	return T(player, "den.seconds", seconds)
end

local function formatMoney(n)
	local s = tostring(n):reverse():gsub("(%d%d%d)", "%1."):reverse()
	return "$" .. s:gsub("^%.", "")
end

-- portal de entrada. back: casilla a la que se vuelve al salir. Devuelve true si ha entrado
function guaridaEnter(player, guarida, back)
	local function refuse(text)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "den.refuse", guarida.name, text))
		return false
	end
	-- el GOD entra sin nivel ni precio, para poder probarlas; las salas y la espera si le cuentan
	local staff = player:getGroup():getAccess()
	if player:getStorageValue(storageFly) == 1 or player:getStorageValue(storageRide) == 1 or player:getStorageValue(storageSurf) > 0 then
		return refuse(T(player, "den.no_ride"))
	end
	local level = getPokemonRequiredLevel(guarida.name)
	if not staff and player:getLevel() < level then
		return refuse(T(player, "den.need_level", level))
	end
	local wait = player:getStorageValue(STORAGE_WAIT) - os.time()
	if wait > 0 then
		return refuse(T(player, "den.wait", minutes(wait, player)))
	end

	local used, free = 0, nil
	for index, room in ipairs(guaridaRooms[guarida.theme]) do
		local key = roomKey(guarida.theme, index)
		local busy = guaridaBusy[key]
		if busy then
			if busy.guarida == guarida then
				used = used + 1
			end
		elseif not free then
			free = {key = key, room = room}
		end
	end
	if not free or used >= guarida.rooms then
		return refuse(T(player, "den.busy"))
	end
	local price = hasProfession(player, "Explorer") and 0 or guarida.price
	if not staff and not player:removeMoney(price) then
		return refuse(T(player, "den.price", formatMoney(price)))
	end

	player:setStorageValue(STORAGE_X, back.x)
	player:setStorageValue(STORAGE_Y, back.y)
	player:setStorageValue(STORAGE_Z, back.z)
	guaridaBusy[free.key] = {guid = player:getGuid(), name = player:getName(), guarida = guarida,
		expires = os.time() + guaridaSettings.duration, pending = {}, warned = {}}

	recallPokemon(player)
	clearRoom(free.room)
	local arrive = Position(free.room.arrive[1], free.room.arrive[2], free.room.z)
	player:teleportTo(arrive)
	arrive:sendMagicEffect(CONST_ME_TELEPORT)
	fillRoom(free.room, guarida)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "den.entered", guarida.name, (staff or price == 0) and "" or " (" .. formatMoney(price) .. ")", minutes(guaridaSettings.duration, player)))
	return true
end

-- cada pocos segundos: salidas, tiempo, reaparicion e intrusos
function guaridaTick()
	local now = os.time()
	for key, busy in pairs(guaridaBusy) do
		local room = roomByKey(key)
		local player = Player(busy.name)
		if not player or player:getGuid() ~= busy.guid then
			release(key)
		elseif not inRoom(room, player:getPosition()) then
			-- ha muerto o ha salido de otra forma; si sigue en la zona de guaridas, se le devuelve al portal
			if guaridaInArea(player:getPosition()) then
				sendOut(player)
			end
			release(key)
		elseif now >= busy.expires then
			guaridaLeave(player, T(player, "den.time_over"))
		else
			local left = busy.expires - now
			for _, mark in ipairs(guaridaSettings.warnings) do
				if left <= mark and not busy.warned[mark] and guaridaSettings.duration > mark then
					busy.warned[mark] = true
					player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "den.left", minutes(mark, player)))
				end
			end
			-- cada muerto tiene su propia cuenta: si caen 8 seguidos, vuelven los 8 juntos
			local missing = busy.guarida.alive - #wildInRoom(room) - #busy.pending
			for _ = 1, missing do
				busy.pending[#busy.pending + 1] = now + busy.guarida.respawn
			end
			-- van en orden: las mas antiguas primero
			while busy.pending[1] and now >= busy.pending[1] do
				table.remove(busy.pending, 1)
				if #wildInRoom(room) < busy.guarida.alive then
					spawnOne(room, busy.guarida, player:getPosition())
				end
			end
		end
	end
	-- nadie puede estar en una sala que no es suya
	for theme, rooms in pairs(guaridaRooms) do
		for index, room in ipairs(rooms) do
			local busy = guaridaBusy[roomKey(theme, index)]
			for _, creature in ipairs(roomCreatures(room, true)) do
				local player = creature:getPlayer()
				if player and not player:getGroup():getAccess() and inRoom(room, player:getPosition())
					and not (busy and busy.guid == player:getGuid()) then
					sendOut(player)
				end
			end
		end
	end
end

-- al desconectarse (se guarda ya fuera) y al entrar (por si el servidor se reinicio con alguien dentro)
function guaridaOnLogout(player)
	if keyOf(player) then
		guaridaLeave(player)
	end
end

function guaridaOnLogin(player)
	if player:getGroup():getAccess() then
		return
	end
	local position = player:getPosition()
	if guaridaInArea(position) and not keyOf(player) then
		sendOut(player)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "den.closed"))
	end
end
