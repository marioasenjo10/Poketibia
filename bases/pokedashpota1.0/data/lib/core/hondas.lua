-- Las Hondas: las cuevas que hay bajo la Liga de Kanto (x 0-716, y 288-1081, pisos 10 a 14). Estaban en
-- el mapa, con sus Pokemon y sus cofres, pero no se podia entrar. La grieta de entrada esta en la Calle Victoria.
-- Textos: data/lang/hondas.lua. Misiones: las "hondas_" de lib/core/progression.lua.

HONDAS_ACTION_ID = 47162
OPCODE_REGION = 119 -- cartel con el nombre de la region (cliente: game_region)
local STORAGE_SEEN = 5200040 -- 1 = ya ha estado

hondas = {
	minLevel = 120,
	entrance = Position(323, 1094, 9),
	entranceFloor = 34329, -- el suelo del refugio azul, alrededor de la grieta
	entranceColumn = 20668, -- columnas con llama violeta
	entranceGuide = Position(326, 1093, 9),
	-- refugios: llegada y guia. Los teletransportes que los unen, la enfermera y las tiendas ya estaban en el mapa
	shelters = {
		{key = "blue", arrival = Position(247, 856, 12), guide = Position(250, 855, 12)},
		{key = "gold", arrival = Position(592, 696, 12), guide = Position(595, 695, 12)},
		{key = "green", arrival = Position(235, 476, 12), guide = Position(238, 475, 12)},
	},
	-- cofres (uid del premio, en `quests`): una sola vez por jugador (isOnceQuest, en weeklyquests.lua)
	chests = {
		[10224] = Position(605, 533, 14), [10227] = Position(533, 469, 12), [10228] = Position(312, 580, 13),
		[10229] = Position(423, 373, 12), [10230] = Position(120, 568, 12), [10231] = Position(585, 696, 11),
		[10232] = Position(472, 708, 12), [10233] = Position(457, 462, 13), [10234] = Position(623, 640, 13),
		[10235] = Position(79, 767, 13), [10236] = Position(275, 945, 10), [10237] = Position(472, 929, 11),
		[10239] = Position(45, 955, 13), [10243] = Position(340, 602, 12),
	},
}

local function isChampion(player)
	return player:getGroup():getAccess() or player:getStorageValue(quests.indigoLeague.prizes[1].uid) > 0
end

-- cartel grande al llegar. La primera vez dice ademas que es una region nueva
function hondasShowTitle(player)
	local first = player:getStorageValue(STORAGE_SEEN) ~= 1
	player:setStorageValue(STORAGE_SEEN, 1)
	player:sendExtendedOpcode(OPCODE_REGION, table.concat({"hondas", player:getLanguage(),
		first and T(player, "hondas.title_new") or "", T(player, "hondas.title_info")}, "|"))
end

-- la grieta: true si ha bajado
function hondasEnter(player)
	if not isChampion(player) then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "hondas.locked"))
		return false
	end
	if player:getLevel() < hondas.minLevel then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "hondas.level", hondas.minLevel))
		return false
	end
	if not player:teleportTo(hondas.shelters[1].arrival) then
		return false
	end
	hondas.shelters[1].arrival:sendMagicEffect(CONST_ME_TELEPORT)
	hondasShowTitle(player)
	-- el aviso y la ventana de la mision salen cuando se ha ido el cartel
	addEvent(function(id)
		local visitor = Player(id)
		if visitor then
			visitor:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(visitor, "hondas.arrived"))
			progressionOnPlace(visitor, "hondas")
		end
	end, 6500, player:getId())
	return true
end

function hondasChestsOpened(player)
	local opened, total = 0, 0
	for uid in pairs(hondas.chests) do
		total = total + 1
		if player:getStorageValue(uid) > 0 then
			opened = opened + 1
		end
	end
	return opened, total
end

-- pista del guia: el cofre sin abrir mas cercano, con su direccion
local function nearestChest(player, from)
	local best, bestDist
	for uid, pos in pairs(hondas.chests) do
		if player:getStorageValue(uid) <= 0 then
			local dist = math.max(math.abs(pos.x - from.x), math.abs(pos.y - from.y))
			if not best or dist < bestDist then
				best, bestDist = pos, dist
			end
		end
	end
	return best, bestDist
end

local function directionKey(from, to)
	local dx, dy = to.x - from.x, to.y - from.y
	local ns = dy < 0 and "n" or "s"
	local ew = dx < 0 and "w" or "e"
	if math.abs(dx) * 2 < math.abs(dy) then
		return ns
	elseif math.abs(dy) * 2 < math.abs(dx) then
		return ew
	end
	return ns .. ew
end

function hondasGuideText(player, guidePosition)
	local shelter
	for _, entry in ipairs(hondas.shelters) do
		if entry.guide.z == guidePosition.z and entry.guide:getDistance(guidePosition) < 10 then
			shelter = entry
		end
	end
	if not shelter then
		return T(player, isChampion(player) and "hondas.guide_door" or "hondas.guide_locked", hondas.minLevel)
	end
	local text = T(player, "hondas.guide_" .. shelter.key)
	local opened, total = hondasChestsOpened(player)
	local chest, dist = nearestChest(player, guidePosition)
	if not chest then
		return text .. " " .. T(player, "hondas.chests_all", total)
	end
	return text .. " " .. T(player, "hondas.chest_hint", opened, total, T(player, "hondas.dir." .. directionKey(guidePosition, chest)),
		math.max(10, math.floor(dist / 10 + 0.5) * 10))
end

local function placeNpc(name, position)
	local npc = Game.createNpc(name, position)
	if not npc then
		print("[Hondas] No se ha podido colocar a " .. name)
		return 0
	end
	if npc.setMasterPos then
		npc:setMasterPos(position)
	end
	return 1
end

-- suelo y columnas alrededor de la grieta, para que se vea que ahi empieza otra region
local function buildEntrance()
	local center = hondas.entrance
	for dx = -1, 1 do
		for dy = -1, 1 do
			local position = Position(center.x + dx, center.y + dy, center.z)
			local tile = Tile(position)
			local ground = tile and tile:getGround()
			if ground then
				ground:transform(hondas.entranceFloor)
			end
		end
	end
	for _, offset in ipairs({{-2, -2}, {2, -2}, {-2, 2}, {2, 2}}) do
		Game.createItem(hondas.entranceColumn, 1, Position(center.x + offset[1], center.y + offset[2], center.z))
	end
end

function hondasBuild()
	buildEntrance()
	local portal = Game.createItem(1387, 1, hondas.entrance)
	if portal then
		portal:setActionId(HONDAS_ACTION_ID)
	end
	local placed = placeNpc("Guia de las Hondas", hondas.entranceGuide)
	for _, shelter in ipairs(hondas.shelters) do
		placed = placed + placeNpc("Guia de las Hondas", shelter.guide)
	end
	print(">> Las Hondas: " .. (portal and "grieta abierta" or "SIN grieta") .. ", " .. placed .. " personajes")
end
