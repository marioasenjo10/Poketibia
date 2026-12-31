-- Simon, guardia de la Calle Victoria (al oeste de Ciudad Verde). Deja pasar a quien tenga las
-- 8 medallas de Kanto. Ya no hay limite diario: el intento semanal es el de la Liga (portero).
local victoryRoad = Position(537, 1095, 7)

local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)              npcHandler:onCreatureAppear(cid)            end
function onCreatureDisappear(cid)           npcHandler:onCreatureDisappear(cid)         end
function onCreatureSay(cid, type, msg)      npcHandler:onCreatureSay(cid, type, msg)    end
function onThink()                          npcHandler:onThink()                        end

-- solo las de Kanto: la lista tambien lleva las de Johto (lib/core/progression.lua)
local function missingBadges(player)
	return progressionMissingBadges(player, "indigoLeague")
end

local function creatureSayCallback(cid, type, msg)
	if not npcHandler:isFocused(cid) then
		return false
	end
	local player = Player(cid)
	if not player then
		return false
	end
	if msgcontains(msg, 'pasar') or msgcontains(msg, 'si') or msgcontains(msg, 'yes') or msgcontains(msg, 'entrar')
			or msgcontains(msg, 'pass') or msgcontains(msg, 'passar') then
		local missing = missingBadges(player)
		if #missing > 0 then
			npcHandler:say(T(player, "simon.need_badges", #missing, table.concat(missing, ", ")), cid)
		else
			npcHandler:say(T(player, "simon.go"), cid)
			player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
			player:teleportTo(victoryRoad)
			victoryRoad:sendMagicEffect(CONST_ME_TELEPORT)
		end
		npcHandler:releaseFocus(cid)
	elseif msgcontains(msg, 'no') or msgcontains(msg, 'adios') or msgcontains(msg, 'bye') or msgcontains(msg, 'n\227o') or msgcontains(msg, 'nao') then
		npcHandler:say(T(player, "simon.come_back"), cid)
		npcHandler:releaseFocus(cid)
	end
	return true
end

local function creatureGreetCallback(cid, message)
	local player = Player(cid)
	if player then
		npcHandler:setMessage(MESSAGE_GREET, T(player, "simon.greet"))
		npcHandler:setMessage(MESSAGE_FAREWELL, T(player, "simon.bye"))
		npcHandler:setMessage(MESSAGE_WALKAWAY, T(player, "simon.bye"))
	end
	return true
end

npcHandler:setCallback(CALLBACK_GREET, creatureGreetCallback)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())
