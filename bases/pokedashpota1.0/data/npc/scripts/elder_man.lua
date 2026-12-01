local storage = quests.elderManQuest.prizes[1].uid

local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)              npcHandler:onCreatureAppear(cid)            end
function onCreatureDisappear(cid)           npcHandler:onCreatureDisappear(cid)         end
function onCreatureSay(cid, type, msg)      npcHandler:onCreatureSay(cid, type, msg)    end
function onThink()                          npcHandler:onThink()                        end

function creatureSayCallback(cid, type, msg)
	if not npcHandler:isFocused(cid) then
		return false
	end
	local player = Player(cid)
	if not player then
		return false
	end
	
	if msgcontains(msg, 'bye') or msgcontains(msg, 'no') or msgcontains(msg, 'nao') then
		selfSay(T(player, "elder.bye"), cid)
		npcHandler:releaseFocus(cid)
	elseif msgcontains(msg, 'mission') or msgcontains(msg, 'quest') or msgcontains(msg, 'mision') or msgcontains(msg, 'missao') then
		selfSay(T(player, "elder.quest"), cid)
	elseif msgcontains(msg, 'pokemon') or msgcontains(msg, 'pokemons') then
		selfSay(T(player, "elder.pokemon"), cid)
	elseif msgcontains(msg, 'ancestral') or msgcontains(msg, 'ancestrais') or msgcontains(msg, 'ancient') or msgcontains(msg, 'elder') then
		selfSay(T(player, "elder.ancient"), cid)
	elseif msgcontains(msg, 'pista') or msgcontains(msg, 'pistas') or msgcontains(msg, 'clue') then
		selfSay(T(player, "elder.clue"), cid)
	elseif msgcontains(msg, 'hieroglifo') or msgcontains(msg, 'hieroglyph') or msgcontains(msg, 'jeroglifico') then
		if player:removeItem("ancient hieroglyph", 1) then
			selfSay(T(player, "elder.stone"), cid)
			player:giveQuestPrize(storage)
			npcHandler:releaseFocus(cid)
		else
			selfSay(T(player, "elder.no_hieroglyph"), cid)
			npcHandler:releaseFocus(cid)
		end	
	end
	return true
end

npcHandler:localize(MESSAGE_GREET, "elder.greet")
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())
