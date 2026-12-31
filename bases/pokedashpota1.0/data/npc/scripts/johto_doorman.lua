-- Guardia de la Liga de Johto (puerta de la montana, Ciudad Endrino). Pide las 8 medallas de Johto y el nivel de la quest
-- johtoLeague (lib/core/newfunctions.lua). Mismas reglas que en Kanto: 25 pociones y 5 revivir por intento, una victoria por semana.
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)			end
function onCreatureSay(cid, type, msg)		npcHandler:onCreatureSay(cid, type, msg)		end
function onThink()				npcHandler:onThink()					end

local function missingBadges(player)
	return progressionMissingBadges(player, "johtoLeague")
end

local function creatureSayCallback(cid, type, msg)
	if not npcHandler:isFocused(cid) then
		return false
	end
	local player = Player(cid)
	if not player then
		return false
	end

	if (msgcontains(msg, "si") or msgcontains(msg, "yes") or msgcontains(msg, "liga") or msgcontains(msg, "league")) and npcHandler.topic[cid] == 0 then
		local missing = missingBadges(player)
		if #missing > 0 then
			npcHandler:say(T(player, "doorman.johto_need_badges", #missing, table.concat(missing, ", ")), cid)
			npcHandler:releaseFocus(cid)
		elseif player:getLevel() < quests.johtoLeague.level then
			npcHandler:say(T(player, "doorman.johto_need_level", quests.johtoLeague.level), cid)
			npcHandler:releaseFocus(cid)
		else
			npcHandler:say(T(player, "doorman.johto_confirm"), cid)
			npcHandler.topic[cid] = 1
		end
	elseif (msgcontains(msg, "si") or msgcontains(msg, "yes")) and npcHandler.topic[cid] == 1 then
		local remaining = johtoLeagueWait(player)
		local leagueEntrance = johtoLeagueArrival(1)
		if remaining <= 0 then
			npcHandler:say(T(player, "doorman.good_luck", player:getName()), cid)
			player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
			player:teleportTo(leagueEntrance)
			leagueEntrance:sendMagicEffect(CONST_ME_TELEPORT)
			player:setOnLeague()
		else
			npcHandler:say(T(player, "doorman.already", formatWait(remaining, player)), cid)
		end
		npcHandler:releaseFocus(cid)
	elseif msgcontains(msg, "no") or msgcontains(msg, "n\227o") or msgcontains(msg, "nao") then
		npcHandler:say(T(player, "doorman.bye"), cid)
		npcHandler:releaseFocus(cid)
	end
	return true
end

local function creatureGreetCallback(cid, message)
	local player = Player(cid)
	if player then
		npcHandler:setMessage(MESSAGE_GREET, T(player, "doorman.johto_greet"))
		npcHandler:setMessage(MESSAGE_FAREWELL, T(player, "doorman.bye"))
		npcHandler:setMessage(MESSAGE_WALKAWAY, T(player, "doorman.bye"))
	end
	return true
end

npcHandler:setCallback(CALLBACK_GREET, creatureGreetCallback)

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())
