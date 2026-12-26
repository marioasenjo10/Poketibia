-- Revisor de las estaciones de tren. Destinos, precios y viaje: data/lib/core/trenes.lua
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)              npcHandler:onCreatureAppear(cid)            end
function onCreatureDisappear(cid)           npcHandler:onCreatureDisappear(cid)         end
function onCreatureSay(cid, type, msg)      npcHandler:onCreatureSay(cid, type, msg)    end
function onThink()                          npcHandler:onThink()                        end

local function options(player, from)
	local parts = {}
	for _, option in ipairs(trainDestinations(player, from)) do
		parts[#parts + 1] = T(player, "train.option", T(player, "train.city." .. option.station.town), option.price)
	end
	return parts
end

local function creatureGreetCallback(cid, message)
	local player = Player(cid)
	local from = trainStationAt(Npc():getPosition())
	if not player or not from then
		return true
	end
	local parts = options(player, from)
	npcHandler:setMessage(MESSAGE_GREET, #parts > 0 and T(player, "train.greet", player:getName(), table.concat(parts, ", "))
		or T(player, "train.none", player:getName()))
	npcHandler:setMessage(MESSAGE_FAREWELL, T(player, "train.bye"))
	npcHandler:setMessage(MESSAGE_WALKAWAY, T(player, "train.bye"))
	return true
end

local function creatureSayCallback(cid, type, msg)
	if not npcHandler:isFocused(cid) then
		return false
	end
	local player = Player(cid)
	local from = trainStationAt(Npc():getPosition())
	if not player or not from then
		return false
	end
	local option = trainFindDestination(player, from, msg)
	if not option then
		local parts = options(player, from)
		if #parts > 0 then
			npcHandler:say(T(player, "train.unknown", table.concat(parts, ", ")), cid)
		end
		return true
	end
	npcHandler:releaseFocus(cid)
	local result = trainTravel(player, option)
	if result ~= true then
		npcHandler:say(T(player, result), cid)
	end
	return true
end

npcHandler:setCallback(CALLBACK_GREET, creatureGreetCallback)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())
