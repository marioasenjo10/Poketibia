-- Guaridas: zonas de caza individuales para los Pokemon fuertes.
--
-- * Un portal por especie. Al entrar se reserva una sala libre de su tematica: una persona por sala.
-- * Una sala libre sirve para cualquier especie de su ambiente. Se construye la primera vez que hace falta y
--   despues se reutiliza: los Pokemon se crean al entrar y se quitan al quedar libre.
-- * Se sale por el portal de la sala. Tambien al acabar el tiempo, morir o desconectarse.
-- * Portal: movements/scripts/guarida.lua (actionid). Reloj: globalevents/scripts/guaridas.lua.
--
-- La entrada de cada especie esta en una ciudad (GUARIDA_SITES), con un guarda; la usan quienes ganaron la Liga.
-- El Profesor Oak dice donde buscarlas (hola, guaridas) y en el mapa del cliente sale la cara de cada Pokemon.
-- Ni las entradas ni las salas estan en el archivo del mapa: las construye este archivo con
-- lib/core/guaridas_datos.lua (guaridaTemplates, GUARIDA_SITES y GUARIDA_BUILD), que se genera.
-- Para anadir una especie: su sitio en ese archivo, su actionid en movements.xml, su npc y una entrada en guaridaList.

guaridaSettings = {
	duration = 60 * 60,      -- tiempo maximo por entrada
	cooldown = 60,           -- espera para volver a entrar
	warnings = {10 * 60, 60},
	exitActionId = 47101,    -- portal de salida de las salas
}

-- Todas las guaridas, salvo lo que diga la suya en la lista.
-- level: nivel minimo para entrar (o el de usar ese Pokemon, si es mas). rooms: jugadores a la vez en cada una.
-- alive: cuantos hay a la vez; respawn: segundos desde que muere uno hasta que vuelve (cada uno cuenta aparte).
-- 60 porque la idea es matar de 8 en 8 y 12 se quedaba muy corto (Mario, 1/12)
-- price: sin el, segun el nivel (guaridaPrices). stone: piedra del encargo diario.
guaridaDefaults = {level = 70, rooms = 10, alive = 60, respawn = 30}
guaridaPrices = {{level = 80, price = 7500}, {level = 0, price = 5000}}

-- Terceras evoluciones fuertes y algunas segundas. En Kanto, las dos primeras generaciones y sus evoluciones;
-- las de Hoenn y Sinnoh se guardan para cuando esten sus mapas (Mario, 29/12). Ambiente, sitio y portal: GUARIDA_SITES
guaridaList = {
	{name = "Gengar", stone = "darkness stone"},
	{name = "Houndoom", stone = "darkness stone"},
	{name = "Charizard", stone = "fire stone"},
	{name = "Arcanine", stone = "fire stone"},
	{name = "Typhlosion", stone = "fire stone"},
	{name = "Magmortar", stone = "fire stone"},
	{name = "Blastoise", stone = "water stone"},
	{name = "Gyarados", stone = "water stone"},
	{name = "Feraligatr", stone = "water stone"},
	{name = "Kingdra", stone = "water stone"},
	{name = "Poliwrath", stone = "water stone"},
	{name = "Golem", stone = "rock stone"},
	{name = "Tyranitar", stone = "rock stone", price = 10000},
	{name = "Steelix", stone = "rock stone"},
	{name = "Rhyperior", stone = "rock stone"},
	{name = "Machamp", stone = "punch stone"},
	{name = "Nidoking", stone = "venom stone"},
	{name = "Nidoqueen", stone = "venom stone"},
	{name = "Venusaur", stone = "leaf stone"},
	{name = "Meganium", stone = "leaf stone"},
	{name = "Scizor", stone = "leaf stone"},
	{name = "Magnezone", stone = "thunder stone"},
	{name = "Electivire", stone = "thunder stone"},
	{name = "Snorlax", stone = "heart stone"},
	{name = "Porygon-Z", stone = "heart stone"},
	{name = "Pidgeot", stone = "heart stone"},
	{name = "Alakazam", stone = "enigma stone"},
	{name = "Lapras", stone = "ice stone"},
	{name = "Mamoswine", stone = "ice stone"},
	{name = "Weavile", stone = "ice stone"},
	{name = "Dragonite", stone = "dragon stone", price = 10000},
}
for _, guarida in ipairs(guaridaList) do
	local site = GUARIDA_SITES[guarida.name]
	guarida.theme, guarida.city, guarida.entryActionId = site.theme, site.city, site.actionId
	for key, value in pairs(guaridaDefaults) do
		if guarida[key] == nil then
			guarida[key] = value
		end
	end
end

-- encargo diario: cada dia toca una guarida (en el orden de la lista) y vale para todos
guaridaOrder = {count = 100, money = 30000, stones = 2}

-- Zona de las salas (las entradas quedan fuera): una cuadricula de huecos lejos de todo el mapa.
-- Si se cambia, tambien el area de la mision den_first (progression.lua).
local GRID = {x = 5000, y = 5000, z = 10, dx = 112, dy = 84, columns = 40, rows = 11}
GUARIDA_AREA = {x1 = GRID.x, y1 = GRID.y, x2 = GRID.x + GRID.columns * GRID.dx, y2 = GRID.y + GRID.rows * GRID.dy, z = GRID.z}

-- datos que no son del personaje: donde volver y hasta cuando espera
local STORAGE_WAIT, STORAGE_X, STORAGE_Y, STORAGE_Z = 5200001, 5200002, 5200003, 5200004
-- encargo diario: dia al que corresponde la cuenta, derrotas (-1 = ya cobrado)
local STORAGE_ORDER_DAY, STORAGE_ORDER_COUNT = 5200005, 5200006

guaridaSlots = guaridaSlots or {} -- salas ya construidas: {theme, box, arrive, spawns, z}
guaridaBusy = guaridaBusy or {}   -- [numero de sala] = {guid, name, guarida, expires, nextSpawn, warned}

function guaridaInArea(position)
	return position.z == GUARIDA_AREA.z and position.x >= GUARIDA_AREA.x1 and position.x <= GUARIDA_AREA.x2
		and position.y >= GUARIDA_AREA.y1 and position.y <= GUARIDA_AREA.y2
end

local function roomByKey(key)
	return guaridaSlots[key]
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

-- ===================== Encargo diario =====================
-- dia (cuenta seguida), derrotas del jugador hoy (-1 = ya cobrado) y guarida que toca
local function orderState(player)
	local now = os.date("*t")
	local day = math.floor(os.time({year = now.year, month = now.month, day = now.day, hour = 12}) / 86400)
	local count = 0
	if player:getStorageValue(STORAGE_ORDER_DAY) == day then
		count = player:getStorageValue(STORAGE_ORDER_COUNT)
	end
	return day, count, guaridaList[day % #guaridaList + 1]
end

function guaridaOrderText(player)
	local _, count, guarida = orderState(player)
	if count < 0 then
		return T(player, "den.order_already", guarida.name)
	end
	return T(player, "den.order_status", guaridaOrder.count, guarida.name, T(player, "den.city." .. guarida.city), count, guaridaOrder.count,
		formatMoney(guaridaOrder.money), guaridaOrder.stones, T(player, "den.stone." .. guarida.stone))
end

-- un salvaje derrotado (creaturescripts/scripts/corpselevel.lua): solo cuenta en la guarida propia del dia
function guaridaOnDefeat(player, name, position)
	if not guaridaInArea(position) then
		return
	end
	local key = keyOf(player)
	local day, count, guarida = orderState(player)
	if not key or guaridaBusy[key].guarida.name ~= guarida.name or count < 0 or name:gsub("^Shiny ", "") ~= guarida.name then
		return
	end
	count = count + 1
	player:setStorageValue(STORAGE_ORDER_DAY, day)
	if count < guaridaOrder.count then
		player:setStorageValue(STORAGE_ORDER_COUNT, count)
		if count % 10 == 0 then
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "den.order_progress", guarida.name, count, guaridaOrder.count))
		end
		return
	end
	player:setStorageValue(STORAGE_ORDER_COUNT, -1)
	player:addMoney(guaridaOrder.money)
	player:addItem(ItemType(guarida.stone):getId(), guaridaOrder.stones)
	player:getPosition():sendMagicEffect(CONST_ME_FIREWORK_YELLOW)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "den.order_done", guarida.name, formatMoney(guaridaOrder.money),
		guaridaOrder.stones, T(player, "den.stone." .. guarida.stone)))
end

-- ===================== Entradas =====================
function guaridaLevel(guarida)
	return math.max(guarida.level, getPokemonRequiredLevel(guarida.name))
end

function guaridaPrice(guarida)
	if guarida.price then
		return guarida.price
	end
	local level = guaridaLevel(guarida)
	for _, step in ipairs(guaridaPrices) do
		if level >= step.level then
			return step.price
		end
	end
	return 0
end

-- lo abre la Liga (vale para quien ya la tuviera ganada)
function guaridaUnlocked(player)
	return player:getGroup():getAccess() or player:getStorageValue(quests.indigoLeague.prizes[1].uid) > 0
end

-- entradas para el mapa del cliente (mappois.lua): la cara del Pokemon donde esta cada una
function guaridaMapPois()
	local parts = {}
	for _, guarida in ipairs(guaridaList) do
		local front = GUARIDA_SITES[guarida.name].front
		parts[#parts + 1] = table.concat({"d", front.x, front.y, front.z, guarida.name, guaridaLevel(guarida), formatMoney(guaridaPrice(guarida))}, ":")
	end
	return table.concat(parts, ";")
end

-- la guarida cuya entrada queda mas cerca de esa casilla
function guaridaNear(position)
	local best, bestDistance
	for _, guarida in ipairs(guaridaList) do
		local guard = GUARIDA_SITES[guarida.name].guard
		local distance = math.abs(guard.x - position.x) + math.abs(guard.y - position.y)
		if guard.z == position.z and distance <= 15 and (not best or distance < bestDistance) then
			best, bestDistance = guarida, distance
		end
	end
	return best
end

-- quita la espera para volver a entrar (/progreso espera)
function guaridaClearWait(player)
	player:setStorageValue(STORAGE_WAIT, 0)
end

-- suelo de las entradas (6 x 3 casillas): ahi los salvajes no hacen dano (creaturescripts/monsterhealthchange.lua)
local safeTiles

function guaridaSafe(position)
	if not safeTiles then
		safeTiles = {}
		for _, guarida in ipairs(guaridaList) do
			local portal = GUARIDA_SITES[guarida.name].portal
			for x = portal.x - 2, portal.x + 3 do
				for y = portal.y - 1, portal.y + 1 do
					safeTiles[x .. ":" .. y .. ":" .. portal.z] = true
				end
			end
		end
	end
	return safeTiles[position.x .. ":" .. position.y .. ":" .. position.z] == true
end

-- lo que dice el guarda de una entrada al saludarle
function guaridaGuardText(player)
	if not guaridaUnlocked(player) then
		return T(player, "den.guard_locked", player:getName())
	end
	local guarida = guaridaNear(player:getPosition()) or guaridaList[1]
	return T(player, "den.guard_greet", player:getName(), guarida.name, minutes(guaridaSettings.duration, player),
		formatMoney(guaridaPrice(guarida)), guaridaLevel(guarida))
end

-- lo que responde el Profesor Oak: donde esta cada una y, aparte, el encargo del dia
function guaridaWhereText(player)
	if not guaridaUnlocked(player) then
		return T(player, "den.locked")
	end
	return T(player, "den.oak_where", #guaridaList), guaridaOrderText(player)
end

-- pone en el mapa una pieza de guaridas_datos.lua con la esquina en x, y, z. Devuelve cuantas casillas
local function placeRows(part, x, y, z, clean)
	local tiles = 0
	for dy, row in ipairs(part.rows) do
		for dx = 1, #row do
			local items = part.key[row:sub(dx, dx)]
			if items then
				local position = Position(x + dx - 1, y + dy - 1, z)
				local tile = Tile(position)
				if not tile then
					Game.createTile(position)
				elseif clean then
					-- entrada en una ciudad: fuera la hierba, las flores y la sombra de debajo
					for _, item in ipairs(tile:getItems() or {}) do
						item:remove()
					end
					if tile:getGround() then
						tile:getGround():remove()
					end
				end
				for _, id in ipairs(items) do
					-- numero negativo: portal con ese actionid
					local item = Game.createItem(id > 0 and id or 1387, 1, position)
					if id < 0 and item then
						item:setAttribute(ITEM_ATTRIBUTE_ACTIONID, -id)
					end
				end
				tiles = tiles + 1
			end
		end
	end
	return tiles
end
guaridaPlaceRows = placeRows -- tambien la usan los retos de grupo (retos.lua)

-- una sala libre de ese ambiente; si no queda ninguna, se construye otra en el siguiente hueco
local function freeSlot(theme)
	for key, slot in ipairs(guaridaSlots) do
		if slot.theme == theme and not guaridaBusy[key] then
			return key, slot
		end
	end
	local key = #guaridaSlots + 1
	if key > GRID.columns * GRID.rows then
		return nil
	end
	local count = 0
	for _, slot in ipairs(guaridaSlots) do
		if slot.theme == theme then
			count = count + 1
		end
	end
	local template = guaridaTemplates[theme][count % #guaridaTemplates[theme] + 1]
	local x = GRID.x + (key - 1) % GRID.columns * GRID.dx
	local y = GRID.y + math.floor((key - 1) / GRID.columns) * GRID.dy
	placeRows(template, x, y, GRID.z)
	local spawns = {}
	for i, spot in ipairs(template.spawns) do
		spawns[i] = {x + spot[1], y + spot[2]}
	end
	local box = template.box
	guaridaSlots[key] = {theme = theme, z = GRID.z, box = {x + box[1], y + box[2], x + box[3], y + box[4]},
		arrive = {x + template.arrive[1], y + template.arrive[2]}, spawns = spawns}
	return key, guaridaSlots[key]
end

-- pone las entradas al arrancar (globalevents/scripts/startup.lua)
function guaridaBuild()
	for _, part in ipairs(GUARIDA_BUILD) do
		placeRows(part, part.x, part.y, part.z, true)
	end
	local placed = 0
	for _, guarida in ipairs(guaridaList) do
		local site = GUARIDA_SITES[guarida.name]
		for _, entry in ipairs({{"Guarda de Guaridas", site.guard}, {"Guarida " .. guarida.name, site.pokemon}}) do
			local npc = Game.createNpc(entry[1], entry[2])
			if not npc then
				print("[Guaridas] No se ha podido colocar a " .. entry[1])
			else
				placed = placed + 1
				if npc.setMasterPos then
					npc:setMasterPos(entry[2])
				end
			end
		end
	end
	print(string.format(">> Guaridas: %d entradas, %d personajes", #GUARIDA_BUILD, placed))
end

-- portal de entrada. back: casilla a la que se vuelve al salir. Devuelve true si ha entrado
function guaridaEnter(player, guarida, back)
	local function refuse(text)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "den.refuse", guarida.name, text))
		return false
	end
	-- el GOD entra sin nivel ni precio, para poder probarlas; las salas y la espera si le cuentan
	local staff = player:getGroup():getAccess()
	if not guaridaUnlocked(player) then
		return refuse(T(player, "den.locked"))
	end
	if player:getStorageValue(storageFly) == 1 or player:getStorageValue(storageRide) == 1 or player:getStorageValue(storageSurf) > 0 then
		return refuse(T(player, "den.no_ride"))
	end
	local level = guaridaLevel(guarida)
	if not staff and player:getLevel() < level then
		return refuse(T(player, "den.need_level", level))
	end
	local wait = player:getStorageValue(STORAGE_WAIT) - os.time()
	if wait > 0 then
		return refuse(T(player, "den.wait", minutes(wait, player)))
	end

	local used = 0
	for _, busy in pairs(guaridaBusy) do
		if busy.guarida.name == guarida.name then
			used = used + 1
		end
	end
	if used >= guarida.rooms then
		return refuse(T(player, "den.busy"))
	end
	local price = hasProfession(player, "Explorer") and 0 or guaridaPrice(guarida)
	if not staff and not player:removeMoney(price) then
		return refuse(T(player, "den.price", formatMoney(price)))
	end

	local key, room = freeSlot(guarida.theme)
	if not key then
		if not staff and price > 0 then
			player:addMoney(price)
		end
		return refuse(T(player, "den.busy"))
	end

	player:setStorageValue(STORAGE_X, back.x)
	player:setStorageValue(STORAGE_Y, back.y)
	player:setStorageValue(STORAGE_Z, back.z)
	guaridaBusy[key] = {guid = player:getGuid(), name = player:getName(), guarida = guarida,
		expires = os.time() + guaridaSettings.duration, pending = {}, warned = {}}

	recallPokemon(player)
	clearRoom(room)
	local arrive = Position(room.arrive[1], room.arrive[2], room.z)
	player:teleportTo(arrive)
	arrive:sendMagicEffect(CONST_ME_TELEPORT)
	fillRoom(room, guarida)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "den.entered", guarida.name, (staff or price == 0) and "" or " (" .. formatMoney(price) .. ")", minutes(guaridaSettings.duration, player)))
	local _, count, today = orderState(player)
	if today == guarida and count >= 0 then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, guaridaOrderText(player))
	end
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
	for key, room in ipairs(guaridaSlots) do
		local busy = guaridaBusy[key]
		for _, creature in ipairs(roomCreatures(room, true)) do
			local player = creature:getPlayer()
			if player and not player:getGroup():getAccess() and inRoom(room, player:getPosition())
				and not (busy and busy.guid == player:getGuid()) then
				sendOut(player)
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
