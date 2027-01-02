-- Nacara, la ciudad sumergida: el fondo del mar entre Ciudad Azulona y Ciudad Azafran (piso 8, x 888-1015, y 969-1050).
-- El fondo estaba en el mapa, pero vacio. Se baja usando una boya roja (actions/scripts/poke/dive.lua) y se sube
-- tocando la cadena que hay al lado de donde se cae. Casillas: atlan_datos.lua. Textos: data/lang/atlan.lua.
-- Misiones: las "atlan_" de lib/core/progression.lua.
dofile('data/lib/core/atlan_datos.lua')

ATLAN_CHAIN = 6274

local FLOOR = 8
local plaza = {x = 949, y = 1006, rangeX = 14, rangeY = 12}
local pearl = Position(949, 983, FLOOR) -- delante de la almeja del templo
local diver = Position(1003, 1014, 7) -- Coralia, en la costa oeste de Ciudad Azafran

-- boyas del mapa -> orilla mas cercana, para quien sube sin un Pokemon que surfee
local buoys = {
	{Position(961, 985, 7), Position(1003, 1015, 7)},
	{Position(949, 1006, 7), Position(1003, 1015, 7)},
	{Position(993, 1014, 7), Position(1003, 1015, 7)},
	{Position(891, 1017, 7), Position(899, 1017, 7)},
	{Position(939, 1040, 7), Position(926, 1028, 7)},
	{Position(1054, 1382, 7), Position(1054, 1376, 7)},
	{Position(1278, 967, 7), Position(1250, 967, 7)},
}

local function buoyOfChain(position)
	for _, buoy in ipairs(buoys) do
		if position.x == buoy[1].x + 1 and position.y == buoy[1].y and position.z == buoy[1].z + 1 then
			return buoy
		end
	end
	return nil
end

-- alrededor de la cadena los salvajes no hacen dano al entrenador (a su Pokemon si): al bajar no da tiempo a nada
local SAFE_RANGE = 3
function atlanSafe(position)
	if position.z ~= FLOOR then
		return false
	end
	for _, buoy in ipairs(buoys) do
		if math.abs(position.x - buoy[1].x - 1) <= SAFE_RANGE and math.abs(position.y - buoy[1].y) <= SAFE_RANGE then
			return true
		end
	end
	return false
end

-- mientras bucea se mira donde esta: llegar a la plaza y encontrar la perla no dependen de pisar una casilla justa
local function watch(playerId)
	local player = Player(playerId)
	if not player or not player:isOnDive() then
		return
	end
	local position = player:getPosition()
	if position.z == FLOOR then
		if math.abs(position.x - plaza.x) <= plaza.rangeX and math.abs(position.y - plaza.y) <= plaza.rangeY then
			if regionShowFirst(player, "atlan") then
				addEvent(watch, 5500, playerId) -- que se vea el cartel antes de la ventana de la mision
				return
			end
			progressionOnPlace(player, "atlan")
		elseif position:getDistance(pearl) <= 2 then
			progressionOnPlace(player, "atlan_pearl")
		end
	end
	addEvent(watch, 2000, playerId)
end

-- al bajar por una boya (dive.lua) y al entrar en el juego si estaba abajo (login.lua)
function atlanOnDive(player, arrived)
	-- el entrenador conserva su aspecto: el dibujo de buzo antiguo lo cambiaba por otro
	player:removeCondition(CONDITION_OUTFIT)
	if arrived then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "atlan.dived"))
	end
	addEvent(watch, 1500, player:getId())
end

-- la cadena: con un Pokemon que surfee fuera se sale a la boya; si no, la corriente lleva a la orilla
function atlanUp(player, chain)
	local buoy = buoyOfChain(chain)
	if not buoy then
		return false
	end
	local summon = hasSummons(player) and player:getSummon()
	local swims = summon and MonsterType(summon:getName()):isSurfable() > 0
	player:setStorageValue(storageDive, -1)
	player:removeCondition(CONDITION_OUTFIT)
	if swims then
		player:teleportTo(buoy[1], false)
	else
		player:teleportTo(buoy[2], false)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "atlan.shore"))
	end
	return true
end

function atlanDiverText(player)
	local key = "start"
	if progressionIsTaskDone(player, "atlan_pearl") then
		key = "end"
	elseif progressionIsTaskDone(player, "atlan_calm") then
		key = "pearl"
	elseif progressionIsTaskDone(player, "atlan_enter") then
		key = "calm"
	end
	return T(player, "atlan.diver_" .. key)
end

-- boyas para el mapa (mappois.lua): "b:x:y:z;..."
function atlanMapPois()
	local parts = {}
	for _, buoy in ipairs(buoys) do
		parts[#parts + 1] = "b:" .. buoy[1].x .. ":" .. buoy[1].y .. ":" .. buoy[1].z
	end
	return table.concat(parts, ";")
end

local function each(runs, visit)
	for y, x, count in runs:gmatch("(%d+) (%d+) (%d+)") do
		for i = 0, count - 1 do
			local position = Position(x + i, tonumber(y), FLOOR)
			local tile = Tile(position)
			if tile then
				visit(position, tile)
			end
		end
	end
end

function atlanBuild()
	local placed = 0
	each(ATLAN_CLEAN, function(_, tile)
		for _, item in ipairs(tile:getItems() or {}) do
			item:remove()
		end
	end)
	for _, entry in ipairs(ATLAN_GROUNDS) do
		each(entry[2], function(_, tile)
			local ground = tile:getGround()
			if ground then
				ground:transform(entry[1])
			end
		end)
	end
	for _, entry in ipairs(ATLAN_ITEMS) do
		each(entry[2], function(position)
			if Game.createItem(entry[1], 1, position) then
				placed = placed + 1
			end
		end)
	end
	ATLAN_CLEAN, ATLAN_GROUNDS, ATLAN_ITEMS = nil, nil, nil
	-- las boyas de los otros dos fondos tambien tienen su cadena
	for _, buoy in ipairs(buoys) do
		local position = Position(buoy[1].x + 1, buoy[1].y, buoy[1].z + 1)
		local tile = Tile(position)
		if tile and not tile:getItemById(ATLAN_CHAIN) then
			Game.createItem(ATLAN_CHAIN, 1, position)
		end
	end
	local npc = Game.createNpc("Coralia", diver)
	if npc and npc.setMasterPos then
		npc:setMasterPos(diver)
	end
	print(">> Nacara: " .. placed .. " objetos" .. (npc and "" or ", falta Coralia"))
end
