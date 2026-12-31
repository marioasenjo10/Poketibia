-- Blue, campeon de la Liga de la Liga Pokemon (combate 5 de 5). Script generado con la misma plantilla
-- para todo el Alto Mando y el campeon: solo cambian el equipo, los textos y a donde se pasa al ganar.
-- level: nivel de fuerza | hp: multiplicador de vida | damage: multiplicador de dano.
-- El ultimo (el "as") es shiny; Blue lleva dos: +25% a todas sus estadisticas (shinyStatMultiplier).
local exitPosition = Position(264, 1074, 7)   -- fuera de la Liga, junto al portero
local nextPosition = nil
local isChampion = true
local pokemons =
{
	[1] = {name = "Pidgeot", level = 98, hp = 4.5, damage = 2.00},
	[2] = {name = "Alakazam", level = 99, hp = 4.5, damage = 2.00},
	[3] = {name = "Rhydon", level = 99, hp = 4.5, damage = 2.00},
	[4] = {name = "Exeggutor", level = 100, hp = 4.5, damage = 2.00},
	[5] = {name = "Shiny Gyarados", level = 100, hp = 3.25, damage = 1.80},
	[6] = {name = "Shiny Arcanine", level = 102, hp = 3.25, damage = 1.80},
}

local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)
npcHandler.talkRadius = 9 -- se le habla desde toda la sala
local introEnds = {} -- hasta cuando dura la escena "VS" (leagueIntro, lib/core/gymfight.lua)

function onCreatureAppear(cid)              npcHandler:onCreatureAppear(cid)            end
function onCreatureDisappear(cid)           npcHandler:onCreatureDisappear(cid)         end
function onCreatureSay(cid, type, msg)      npcHandler:onCreatureSay(cid, type, msg)    end
function onThink()                          npcHandler:onThink()                        end

-- teletransporte a la sala siguiente (si la casilla exacta esta ocupada, prueba las de al lado)
local function teleportNear(player, position)
	for offset = 0, 4 do
		for _, dx in ipairs(offset == 0 and {0} or {-offset, offset}) do
			local pos = Position(position.x + dx, position.y, position.z)
			local tile = Tile(pos)
			if tile and tile:getGround() and tile:queryAdd(player) == RETURNVALUE_NOERROR then
				player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
				player:teleportTo(pos)
				pos:sendMagicEffect(CONST_ME_TELEPORT)
				return true
			end
		end
	end
	player:teleportTo(position, true)
	return false
end

local function leaveLeague(player)
	player:setOutLeague()
	teleportNear(player, exitPosition)
end

local function creatureGreetCallback(cid, message)
	if message == nil then
		return true
	end
	if npcHandler:hasFocus() then
		selfSay(T(Player(cid), "gym.wait_turn", Player(cid):getName()))
		return false
	end
	local player = Player(cid)
	if player then
		npcHandler:setMessage(MESSAGE_GREET, T(player, "league.blue.greet"))
		npcHandler:setMessage(MESSAGE_FAREWELL, T(player, "league.ready"))
		npcHandler:setMessage(MESSAGE_WALKAWAY, T(player, "league.ready"))
	end
	return true
end

local function sendToExit(cid)
	local player = Player(cid)
	selfSay(T(player, "league.restart", player:getName()), cid)
	npcHandler:releaseFocus(cid)
	leaveLeague(player)
	return true
end

local function creatureSayCallback(cid, type, msg)
	if not npcHandler:isFocused(cid) then
		return false
	end
	local player = Player(cid)
	if not player then
		return false
	end
	if msgcontains(msg, 'rendir') or msgcontains(msg, 'desistir') or msgcontains(msg, 'salir') or msgcontains(msg, 'leave') or msgcontains(msg, 'surrender') then
		selfSay(T(player, "gym.come_back"), cid)
		npcHandler:releaseFocus(cid)
		leaveLeague(player)
	elseif msgcontains(msg, 'bye') or msgcontains(msg, 'adios') or msgcontains(msg, 'no') or msgcontains(msg, 'n\227o') or msgcontains(msg, 'nao') then
		selfSay(T(player, "league.wait"), cid)
		npcHandler:releaseFocus(cid)
	elseif npcHandler.topic[cid] == 1 then
		return true -- ya esta luchando
	elseif msgcontains(msg, 'yes') or msgcontains(msg, 'si') then
		if not player:isOnLeague() then
			selfSay(T(player, "league.not_in"), cid)
			npcHandler:releaseFocus(cid)
		else
			selfSay(T(player, "league.blue.accept"), cid)
			npcHandler.topic[cid] = 1
			npcHandler:setMaxIdleTime(600)
			player:setDuelWithNpc()
			introEnds[cid] = leagueIntro(player, "blue", pokemons)
		end
	end
	return true
end

local function creatureOnReleaseFocusCallback(cid)
	introEnds[cid] = nil
	local npc = Npc()
	if hasSummons(npc) then
		local monster = npc:getSummons()[1]
		monster:getPosition():sendMagicEffect(balls.pokeball.effectRelease)
		if gymSummonDamage then
			gymSummonDamage[monster:getId()] = nil
		end
		monster:remove()
	end
	local player = Player(cid)
	if player then
		player:unsetDuelWithNpc()
	end
	return true
end

local function creatureOnDisapearCallback(cid)
	local player = Player(cid)
	if not player then
		npcHandler:updateFocus()
		return true
	end
	if npcHandler:isFocused(cid) then
		if getDistanceTo(cid) >= 0 and getDistanceTo(cid) <= 8 then
			return false
		end
		sendToExit(cid)
	end
	return true
end

local function onVictory(player, cid)
	if isChampion then
		selfSay(T(player, "league.blue.win"), cid)
		-- desde aqui cuenta la semana de espera del portero (perder no gasta nada)
		player:setStorageValue(storageLeagueWinTime, os.time())
		-- la primera vez: trofeo y tarea de la historia; todas las semanas: premio semanal de nivel 100
		local firstWin = player:getStorageValue(quests.indigoLeague.prizes[1].uid) <= 0
		if firstWin then
			player:giveQuestPrize(quests.indigoLeague.prizes[1].uid)
			player:addMoney(weeklyReward.leagueFirstWinMoney)
			player:sendTextMessage(MESSAGE_INFO_DESCR, T(player, "league.first_money"))
			if progressionOnBadge then
				progressionOnBadge(player, "indigoLeague")
			end
		end
		if giveWeeklyReward then
			giveWeeklyReward(player, quests.indigoLeague.level, TPhrase(player, "Liga Pokemon"), weeklyReward.leagueRunes)
		end
		i18nBroadcast(firstWin and "league.broadcast_new" or "league.broadcast_again", player:getName())
		if firstWin then
			professionOnLeagueWin(player) -- escena del campeon y eleccion de profesion
		end
		leaveLeague(player)
	else
		selfSay(T(player, "league.blue.win"), cid)
		teleportNear(player, nextPosition)
	end
	npcHandler:releaseFocus(cid)
end

local function creatureOnThinkCallback()
	if npcHandler:hasFocus() then
		local npc = Npc()
		local npcPosition = npc:getPosition()
		local spectators = Game.getSpectators(npcPosition, false, true)
		for i = 1, #spectators do
			local player = spectators[i]
			local cid = player:getId()
			if npcHandler:isFocused(cid) and npcHandler.topic[cid] == 1 and os.time() >= (introEnds[cid] or 0) then
				local duelStatus = player:getDuelWithNpcStatus()
				local monster = npc:getSummons()[1]
				if not monster then
					if pokemons[duelStatus] then
						selfSay(T(player, "gym.choose", pokemons[duelStatus].name))
						npcPosition:getNextPosition(npc:getDirection())
						monster = Game.createMonster(pokemons[duelStatus].name, npcPosition, false, true, pokemons[duelStatus].level, 0)
						npcPosition:sendMagicEffect(balls.pokeball.effectRelease)
						monster:setMaster(npc)
						local health = math.floor(monster:getTotalHealth() * (pokemons[duelStatus].hp or 3))
						monster:setMaxHealth(health)
						monster:setHealth(health)
						if gymSummonDamage then
							gymSummonDamage[monster:getId()] = pokemons[duelStatus].damage or 1.0
						end
						monster:changeSpeed(-monster:getSpeed() + monster:getTotalSpeed())
						player:increaseDuelWithNpcStatus()
					else
						onVictory(player, cid)
						return true
					end
				end
				if hasSummons(player) and hasSummons(npc) then
					monster:selectTarget(player:getSummons()[1])
				end
				local pokeballs = player:getPokeballs()
				local pokemonsAlive = 0
				for i = 1, #pokeballs do
					local ball = pokeballs[i]
					if ballCanFight(player, ball) then
						pokemonsAlive = pokemonsAlive + 1
					end
				end
				if pokemonsAlive == 0 then
					sendToExit(cid)
				end
			end
		end
	end
	return true
end

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:setCallback(CALLBACK_ONTHINK, creatureOnThinkCallback)
npcHandler:setCallback(CALLBACK_ONRELEASEFOCUS, creatureOnReleaseFocusCallback)
npcHandler:setCallback(CALLBACK_CREATURE_DISAPPEAR, creatureOnDisapearCallback)
npcHandler:setCallback(CALLBACK_GREET, creatureGreetCallback)
npcHandler:addModule(FocusModule:new())
