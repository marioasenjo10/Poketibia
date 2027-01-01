-- Clara y Tomeu, de Pueblo Primavera (data/lib/core/pueblo_primavera.lua). Textos: data/lang/primavera.lua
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
		local key = "village." .. Npc():getName():lower()
		npcHandler:setMessage(MESSAGE_GREET, T(player, key .. (progressionIsTaskDone(player, "johto_league") and "_end" or "")))
		npcHandler:setMessage(MESSAGE_FAREWELL, T(player, key .. "_bye"))
		npcHandler:setMessage(MESSAGE_WALKAWAY, T(player, key .. "_bye"))
	end
	return true
end

npcHandler:setCallback(CALLBACK_GREET, creatureGreetCallback)
npcHandler:addModule(FocusModule:new())
