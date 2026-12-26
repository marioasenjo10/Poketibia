-- Tren de Kanto: un revisor en cada estacion vende billetes a las ciudades ya descubiertas.
-- Las estaciones estan en el piso 4, encima de la calle. El revisor es data/npc/Revisor.xml y lo coloca
-- placeTrainStaff() al arrancar (globalevents/scripts/startup.lua): el mapa no se toca.
TRAIN_PRICE = 20 -- por parada

-- en el orden de la linea. town: principio del nombre de la ciudad en el mapa
TRAIN_STATIONS = {
	{ town = "pallet", npc = Position(709, 1214, 4), arrive = Position(709, 1216, 4), es = "Paleta", en = "Pallet" },
	{ town = "pewter", npc = Position(712, 857, 4), arrive = Position(712, 859, 4), es = "Plateada", en = "Pewter" },
	{ town = "cerulean", npc = Position(1040, 887, 4), arrive = Position(1040, 889, 4), es = "Celeste", en = "Cerulean" },
	{ town = "saffron", npc = Position(1048, 1050, 4), arrive = Position(1048, 1052, 4), es = "Azafrán", en = "Saffron" },
	{ town = "vermilion", npc = Position(1048, 1208, 4), arrive = Position(1048, 1210, 4), es = "Carmín", en = "Vermilion" },
	{ town = "cinnabar", npc = Position(871, 1402, 4), arrive = Position(871, 1404, 4), es = "Canela", en = "Cinnabar" },
}

for _, station in ipairs(TRAIN_STATIONS) do
	i18nAdd("train.city." .. station.town, station.es, station.en, station.en)
end

function placeTrainStaff()
	for _, station in ipairs(TRAIN_STATIONS) do
		local npc = Game.createNpc("Revisor", station.npc)
		if npc then
			if npc.setMasterPos then npc:setMasterPos(station.npc) end
		else
			print("[Tren] No se ha podido colocar el revisor de " .. station.es)
		end
	end
end

local function findTownId(name)
	for _, town in ipairs(Game.getTowns()) do
		if town:getName():lower():find(name, 1, true) == 1 then
			return town:getId()
		end
	end
	return nil
end

-- estacion en la que esta esa posicion
function trainStationAt(position)
	for index, station in ipairs(TRAIN_STATIONS) do
		if position.z == station.npc.z and position:getDistance(station.npc) <= 15 then
			return index, station
		end
	end
	return nil
end

-- a donde puede ir: { {station =, price =}, ... }
function trainDestinations(player, from)
	local list = {}
	for index, station in ipairs(TRAIN_STATIONS) do
		local townId = findTownId(station.town)
		if index ~= from and townId and player:hasDiscoveredTown(townId) then
			list[#list + 1] = { station = station, price = math.abs(index - from) * TRAIN_PRICE }
		end
	end
	return list
end

-- sin tildes ni mayusculas, para comparar lo que escribe el jugador
local PLAIN = { ["\225"] = "a", ["\233"] = "e", ["\237"] = "i", ["\243"] = "o", ["\250"] = "u", ["\193"] = "a", ["\205"] = "i" }
local function plain(text)
	return (text:gsub("[\193-\250]", PLAIN):lower())
end

-- destino que nombra el mensaje (en cualquier idioma)
function trainFindDestination(player, from, message)
	local wanted = plain(message)
	for _, option in ipairs(trainDestinations(player, from)) do
		for _, name in ipairs(i18nTexts["train.city." .. option.station.town]) do
			if wanted:find(plain(name), 1, true) then
				return option
			end
		end
	end
	return nil
end

local function freeTile(player, position)
	for _, offset in ipairs({ {0, 0}, {-1, 0}, {1, 0}, {-1, -1}, {1, -1}, {0, -1} }) do
		local pos = Position(position.x + offset[1], position.y + offset[2], position.z)
		local tile = Tile(pos)
		if tile and tile:getGround() and tile:queryAdd(player) == RETURNVALUE_NOERROR then
			return pos
		end
	end
	return position
end

-- cobra y lleva al jugador. Devuelve true, o la clave del texto que explica por que no
function trainTravel(player, option)
	if player:isPzLocked() or player:getCondition(CONDITION_INFIGHT, CONDITIONID_DEFAULT) then
		return "train.fight"
	end
	if player:isOnFly() or player:isOnSurf() then
		return "train.mounted"
	end
	if player:getMoney() < option.price then
		return "npc.no_money"
	end
	player:removeMoney(option.price)
	local destination = freeTile(player, option.station.arrive)
	player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
	player:teleportTo(destination)
	destination:sendMagicEffect(CONST_ME_TELEPORT)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "train.arrived", T(player, "train.city." .. option.station.town), option.price))
	return true
end
