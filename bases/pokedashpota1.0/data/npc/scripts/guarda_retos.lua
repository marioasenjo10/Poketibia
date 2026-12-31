-- Guarda de la entrada de un reto de grupo (data/lib/core/retos.lua)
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
		npcHandler:setMessage(MESSAGE_GREET, retoGuardText(player))
		npcHandler:setMessage(MESSAGE_FAREWELL, T(player, "den.guard_bye"))
		npcHandler:setMessage(MESSAGE_WALKAWAY, T(player, "den.guard_bye"))
	end
	return true
end

npcHandler:setCallback(CALLBACK_GREET, creatureGreetCallback)
npcHandler:addModule(FocusModule:new())
