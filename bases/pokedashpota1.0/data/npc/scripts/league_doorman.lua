-- Portero de la Liga Pokemon (Meseta Anil). Pide las 8 medallas de Kanto y el nivel de la quest
-- indigoLeague (lib/core/newfunctions.lua). Si pierdes puedes volver a intentarlo las veces que quieras;
-- al ganar hay que esperar una semana (Mario, 1/12). Cada victoria da el premio semanal (lib/core/weeklyquests.lua).
-- Dentro: 25 pociones y 5 revivir por intento (Player:canUsePotionOnLeague / canUseReviveOnLeague).
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)			end
function onCreatureSay(cid, type, msg)		npcHandler:onCreatureSay(cid, type, msg)		end
function onThink()				npcHandler:onThink()					end

local leagueCooldownHours = 7 * 24
local leagueEntrance = Position(254, 1071, 7) -- sala de Lorelei

local function missingBadges(player)
	local missing = {}
	for _, gym in ipairs(progressionGyms or {}) do
		local quest = quests[gym.badge]
		if gym.badge ~= "indigoLeague" and quest and player:getStorageValue(quest.prizes[1].uid) <= 0 then
			missing[#missing + 1] = TPhrase(player, gym.medal)
		end
	end
	return missing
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
			npcHandler:say(T(player, "doorman.need_badges", #missing, table.concat(missing, ", ")), cid)
			npcHandler:releaseFocus(cid)
		elseif player:getLevel() < quests.indigoLeague.level then
			npcHandler:say(T(player, "doorman.need_level", quests.indigoLeague.level), cid)
			npcHandler:releaseFocus(cid)
		else
			npcHandler:say(T(player, "doorman.confirm"), cid)
			npcHandler.topic[cid] = 1
		end
	elseif (msgcontains(msg, "si") or msgcontains(msg, "yes")) and npcHandler.topic[cid] == 1 then
		local last = math.max(0, player:getStorageValue(storageLeagueWinTime))
		local remaining = leagueCooldownHours * 3600 - (os.time() - last)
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
		npcHandler:setMessage(MESSAGE_GREET, T(player, "doorman.greet"))
		npcHandler:setMessage(MESSAGE_FAREWELL, T(player, "doorman.bye"))
		npcHandler:setMessage(MESSAGE_WALKAWAY, T(player, "doorman.bye"))
	end
	return true
end

npcHandler:setCallback(CALLBACK_GREET, creatureGreetCallback)

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())
