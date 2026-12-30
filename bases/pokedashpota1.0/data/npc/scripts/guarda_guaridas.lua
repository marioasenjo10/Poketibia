-- Guarda de la entrada de una guarida: precio y encargo del dia (data/lib/core/guaridas.lua)
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)              npcHandler:onCreatureAppear(cid)            end
function onCreatureDisappear(cid)           npcHandler:onCreatureDisappear(cid)         end
function onCreatureSay(cid, type, msg)      npcHandler:onCreatureSay(cid, type, msg)    end
function onThink()                          npcHandler:onThink()                        end

local function creatureGreetCallback(cid, message)
	local player = Player(cid)
	if player then
		npcHandler:setMessage(MESSAGE_GREET, guaridaGuardText(player))
		npcHandler:setMessage(MESSAGE_FAREWELL, T(player, "den.guard_bye"))
		npcHandler:setMessage(MESSAGE_WALKAWAY, T(player, "den.guard_bye"))
	end
	return true
end

local function creatureSayCallback(cid, type, msg)
	if not npcHandler:isFocused(cid) then
		return false
	end
	local player = Player(cid)
	if player and (msgcontains(msg, "encargo") or msgcontains(msg, "encomenda") or msgcontains(msg, "order")) then
		npcHandler:say(guaridaOrderText(player), cid)
	end
	return true
end

npcHandler:setCallback(CALLBACK_GREET, creatureGreetCallback)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())
