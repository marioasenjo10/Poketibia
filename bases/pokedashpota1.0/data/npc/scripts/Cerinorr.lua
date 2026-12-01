local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)			end
function onCreatureSay(cid, type, msg)		npcHandler:onCreatureSay(cid, type, msg)		end
function onThink()				npcHandler:onThink()					end

-- Travel
local function addTravelKeyword(keyword, cost, destination)
	local travelKeyword = keywordHandler:addKeyword({keyword}, StdModule.say, {npcHandler = npcHandler, textKey = "safari.confirm", cost = cost})
	travelKeyword:addChildKeyword({'yes'}, StdModule.travel, {npcHandler = npcHandler, premium = true, cost = cost,  destination = destination})
	travelKeyword:addChildKeyword({'sim'}, StdModule.travel, {npcHandler = npcHandler, premium = true, cost = cost, destination = destination})
	travelKeyword:addChildKeyword({'si'}, StdModule.travel, {npcHandler = npcHandler, premium = true, cost = cost, destination = destination})
	travelKeyword:addChildKeyword({'no'}, StdModule.say, {npcHandler = npcHandler, textKey = "npc.maybe_later", reset = true})
end

addTravelKeyword('saffari', 100000, Position(1748, 2154, 7))


npcHandler:localize(MESSAGE_GREET, "safari.greet")
npcHandler:localize(MESSAGE_FAREWELL, "safari.bye")
npcHandler:localize(MESSAGE_WALKAWAY, "npc.bye")
npcHandler:addModule(FocusModule:new())
