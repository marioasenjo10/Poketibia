local storageCathemAll = quests.cathemAll.prizes[1].uid
local storageIndigoLeague = quests.indigoLeague.prizes[1].uid
local storageOakRequest = quests.oakRequest.prizes[1].uid
local storageCeruleanCave = quests.ceruleanCave.prizes[1].uid
local storageCeruleanCave2 = quests.ceruleanCave.prizes[2].uid
local storageCeruleanCave3 = quests.ceruleanCave.prizes[3].uid
local storageThePokemaster = quests.thePokemaster.prizes[1].uid
local storageRedRequest = quests.redRequest.prizes[1].uid
local legendaryIndex = {144, 145, 146, 150, 151, 243, 244, 245, 249, 250, 251, 377, 378, 379, 380, 381, 382, 383, 384, 385, 386}

local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)              npcHandler:onCreatureAppear(cid)            end
function onCreatureDisappear(cid)           npcHandler:onCreatureDisappear(cid)         end
function onCreatureSay(cid, type, msg)      npcHandler:onCreatureSay(cid, type, msg)    end
function onThink()                          npcHandler:onThink()                        end

local function creatureSayCallback(cid, type, msg)
	if not npcHandler:isFocused(cid) then
		return false
	end	
	if msgcontains(msg, 'johto') then
		local player = Player(cid)
		if progressionTravel(player, "johto") then
			selfSay(T(player, "johto.travel_go"), cid)
		else
			selfSay(T(player, "johto.not_yet"), cid)
		end
		npcHandler:releaseFocus(cid)
	elseif msgcontains(msg, 'guarida') or msgcontains(msg, 'tocas') or msgcontains(msg, 'dens') then
		-- donde esta cada guarida (lib/core/guaridas.lua)
		local player = Player(cid)
		local where, order = guaridaWhereText(player)
		selfSay(where, cid)
		if order then
			selfSay(order, cid)
		end
		npcHandler:releaseFocus(cid)
	elseif msgcontains(msg, 'bye') or msgcontains(msg, 'no') or msgcontains(msg, 'nao') or msgcontains(msg, 'adios') or msgcontains(msg, 'tchau') then
		selfSay(T(Player(cid), "oak.bye"), cid)
		npcHandler:releaseFocus(cid)
	elseif (msgcontains(msg, 'quest') or msgcontains(msg, 'mission') or msgcontains(msg, 'help') or msgcontains(msg, 'ajuda') or msgcontains(msg, 'ayuda') or msgcontains(msg, 'mision') or msgcontains(msg, 'missao') or msgcontains(msg, 'problem')) then
		local player = Player(cid)
		if player:getStorageValue(storageOakRequest) > 0 then
			if player:getLevel() >= quests.thePokemaster.level then
				if not (player:getStorageValue(storageCeruleanCave) == 1 or player:getStorageValue(storageCeruleanCave2) == 1 or player:getStorageValue(storageCeruleanCave3) == 1) then
					selfSay(T(player, "oak.mewtwo_pending"), cid)
					npcHandler:releaseFocus(cid)
				else
					if player:getStorageValue(storageThePokemaster) <= 0 then
						selfSay(T(player, "oak.mewtwo_done_1"), cid)
						selfSay(T(player, "oak.mewtwo_done_2"), cid)
						selfSay(T(player, "oak.mewtwo_done_3"), cid)
						selfSay(T(player, "oak.mewtwo_done_4"), cid)
						player:giveQuestPrize(storageThePokemaster)
						npcHandler:releaseFocus(cid)
					else
						if player:getStorageValue(storageRedRequest) <= 0 then
							selfSay(T(player, "oak.find_red"), cid)
							npcHandler:releaseFocus(cid)
						else
							selfSay(T(player, "oak.help_catalog"), cid)
						end
					end
				end
			else
				selfSay(T(player, "oak.too_weak", quests.thePokemaster.level), cid)
				npcHandler:releaseFocus(cid)
			end
		else
			if player:getLevel() >= quests.oakRequest.level then
				if player:getStorageValue(storageIndigoLeague) > 0 then
					selfSay(T(player, "oak.cerulean_request"), cid)
					player:setStorageValue(storageOakRequest, 1)
					npcHandler:releaseFocus(cid)
				else
					selfSay(T(player, "oak.after_league"), cid)
					npcHandler:releaseFocus(cid)
				end
			else
				selfSay(T(player, "oak.too_weak", quests.oakRequest.level), cid)
				npcHandler:releaseFocus(cid)
			end
		end
	elseif msgcontains(msg, 'catch') or msgcontains(msg, 'catalogar') or msgcontains(msg, 'capturar') or msgcontains(msg, 'catalog') then
		local player = Player(cid)
		if player:getStorageValue(storageCathemAll) <= 0 then
			selfSay(T(player, "oak.catalog_offer"), cid)
			npcHandler.topic[cid] = 1
		elseif player:getStorageValue(storageCathemAll) == 1 then
			local catchRemainTable = {}
			for i = 1, 386 do
				if not isInArray(legendaryIndex, i) then 
					table.insert(catchRemainTable, i)
				end
			end
			local catchRemain = player:getCatchRemain(catchRemainTable)
			if catchRemain == 0 then
				if player:getLevel() >= quests.cathemAll.level then
					selfSay(T(player, "oak.catalog_prize"), cid)
					player:giveQuestPrize(storageCathemAll, true)
					player:setStorageValue(storageCathemAll, 2)
					npcHandler:releaseFocus(cid)
				else
					selfSay(T(player, "oak.catalog_level", quests.cathemAll.level), cid)
					npcHandler:releaseFocus(cid)
				end
			else		
				selfSay(T(player, "oak.catalog_remaining", catchRemain), cid)
				npcHandler:releaseFocus(cid)
			end
		else
			selfSay(T(player, "oak.catalog_already"), cid)
			npcHandler:releaseFocus(cid)			
		end
	elseif (msgcontains(msg, 'yes') or msgcontains(msg, 'sim') or msg:lower() == 'si' or msg:lower() == 's\237') and npcHandler.topic[cid] == 1 then
		local player = Player(cid)
		selfSay(T(player, "oak.catalog_accept"), cid)
		player:setStorageValue(storageCathemAll, 1)
		npcHandler:releaseFocus(cid)
	end
	return true
end

-- jugador nuevo sin Pokemon: Oak le recibe con las ventanas de la intro (progression.lua)
local function creatureGreetCallback(cid, message)
	local player = Player(cid)
	if player and progressionNeedsStarter and progressionNeedsStarter(player) then
		selfSay(T(player, "oak.waiting_starter", player:getName()), cid)
		progressionShowOakIntro(player)
		return false
	end
	local index, task
	if player and progressionGetActiveTask then
		index, task = progressionGetActiveTask(player)
	end
	if player and progressionOnOakGreet and progressionOnOakGreet(player) then
		return false
	end
	if index and task.id == "julie_meet" then
		selfSay(T(player, "oak.go_julie", player:getName()), cid)
		return false
	end
	if player then
		-- saludo y despedidas en el idioma de quien habla (los del XML quedan sin usar)
		local greet = player:isOnProgression() and progressionHasJohto(player) and "johto.oak_greet" or "oak.greet"
		npcHandler:setMessage(MESSAGE_GREET, T(player, greet, player:getName()))
		npcHandler:setMessage(MESSAGE_FAREWELL, T(player, "oak.farewell"))
		npcHandler:setMessage(MESSAGE_WALKAWAY, T(player, "oak.farewell"))
	end
	return true
end

npcHandler:setCallback(CALLBACK_GREET, creatureGreetCallback)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:setCallback(CALLBACK_ONTHINK, creatureOnThinkCallback)
npcHandler:setCallback(CALLBACK_ONRELEASEFOCUS, creatureOnReleaseFocusCallback)
npcHandler:addModule(FocusModule:new())
