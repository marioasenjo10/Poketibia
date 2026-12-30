local storage = quests.earthBadge.prizes[1].uid
-- revancha amistosa: si ya tienes la medalla se puede volver a luchar, sin premio
local rematch = {}
-- Octavo y ultimo gimnasio de Kanto (medalla Tierra). Pensado para un entrenador de nivel ~90:
-- con un Pokemon de tipo Agua, Planta o Hielo se gana justo.
-- level: nivel de fuerza (misma curva que el entrenador) | hp: multiplicador de vida
-- damage: multiplicador de dano. Valores calculados con el simulador de combate.
local pokemons =
{
	-- equipo completo de 6; al ser tantos, cada uno tiene multiplicadores mas bajos para no alargar
	[1] = {name = "Shiny Dugtrio", level = 86, hp = 4.6, damage = 1.8},
	[2] = {name = "Shiny Persian", level = 86, hp = 2.75, damage = 1.8},
	[3] = {name = "Nidoqueen", level = 87, hp = 3.25, damage = 1.9},
	[4] = {name = "Golem", level = 88, hp = 3.25, damage = 1.95},
	[5] = {name = "Nidoking", level = 89, hp = 3.5, damage = 2.0},
	[6] = {name = "Shiny Rhydon", level = 90, hp = 4, damage = 2.2},
}

local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)
-- se le habla desde todo el gimnasio
npcHandler.talkRadius = 18
-- el combate no empieza hasta que el retador pisa su puesto, al otro lado de la pista (lib/core/gymfight.lua)
local fight = GymFight.new({spot = Position(751, 1074, 6), area = {x0 = 742, y0 = 1068, x1 = 752, y1 = 1081, z = 6},
	leader = "giovanni", team = {"Shiny Dugtrio", "Shiny Persian", "Nidoqueen", "Golem", "Nidoking", "Shiny Rhydon"}})

function onCreatureAppear(cid)              npcHandler:onCreatureAppear(cid)            end
function onCreatureDisappear(cid)           npcHandler:onCreatureDisappear(cid)         end
function onCreatureSay(cid, type, msg)      npcHandler:onCreatureSay(cid, type, msg)    end
function onThink()                          npcHandler:onThink()                        end

local function creatureGreetCallback(cid, message)
	if message == nil then
		return true
	end
	if npcHandler:hasFocus() then
		selfSay(gymWaitMessage(cid))
		return false
	end
	local player = Player(cid)
	if player then
		npcHandler:setMessage(MESSAGE_GREET, T(player, "gym.giovanni.greet"))
		npcHandler:setMessage(MESSAGE_FAREWELL, T(player, "gym.giovanni.decline"))
		npcHandler:setMessage(MESSAGE_WALKAWAY, T(player, "gym.giovanni.decline"))
	end
	return true
end

local function creatureSayCallback(cid, type, msg)
	if not npcHandler:isFocused(cid) then
		return false
	end	
	if msgcontains(msg, 'bye') or msgcontains(msg, 'adios') or msgcontains(msg, 'no') or msgcontains(msg, 'nao') or msgcontains(msg, 'n\227o') or msgcontains(msg, 'tchau') then
		selfSay(T(Player(cid), "gym.come_back"), cid)
		npcHandler:releaseFocus(cid)
	elseif npcHandler.topic[cid] == 1 then
		return true
	elseif msgcontains(msg, 'revancha') or msgcontains(msg, 'revanche') or msgcontains(msg, 'rematch') then
		local player = Player(cid)
		if player and player:getStorageValue(storage) > 0 then
			selfSay(T(player, "gym.rematch_start"), cid)
			rematch[cid] = true
			npcHandler.topic[cid] = 1
			npcHandler:setMaxIdleTime(600)
			fight:request(player)
		elseif player then
			selfSay(T(player, "gym.must_win_first"), cid)
		end
	elseif msgcontains(msg, 'yes') or msgcontains(msg, 'si') or msgcontains(msg, 'sim') then
		local player = Player(cid)
		if player then
			-- se puede retar sin la tarea previa: al ganar se completa sola (progressionOnBadge)
			if player:getStorageValue(storage) <= 0 then
				selfSay(T(player, "gym.giovanni.accept"), cid)
				npcHandler.topic[cid] = 1
				npcHandler:setMaxIdleTime(600)
				fight:request(player)
			else
				-- ya tiene la medalla: "si" es directamente la revancha amistosa
				selfSay(T(player, "gym.rematch_start"), cid)
				rematch[cid] = true
				npcHandler.topic[cid] = 1
				npcHandler:setMaxIdleTime(600)
				fight:request(player)
			end
		end
	end
	return true
end

local function creatureOnReleaseFocusCallback(cid)
	rematch[cid] = nil
	fight:stop(cid)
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
		fight:stop(cid)
		npcHandler:updateFocus()
		return true
	end
	if npcHandler:isFocused(cid) then
		if getDistanceTo(cid) >= 0 and getDistanceTo(cid) <= 18 then
			return false
		end
		selfSay(T(player, "gym.next_time", player:getName()), cid)
		npcHandler:releaseFocus(cid)
	end
	return true
end

local function creatureOnThinkCallback()
	-- 6 minutos de combate como mucho (cuenta atras en el cliente)
	if gymDuelTimeUp(npcHandler) then
		return true
	end
	if npcHandler:hasFocus() then
		local npc = Npc()
		local npcPosition = npc:getPosition()
		local spectators = Game.getSpectators(npcPosition, false, true, 18, 18, 12, 12)
		for i = 1, #spectators do
			local player = spectators[i]
			local cid = player:getId()
			local phase
			if npcHandler:isFocused(cid) and npcHandler.topic[cid] == 1 then
				phase = fight:think(player)
				if phase == "start" then
					-- a partir de aqui es un duelo: no antes, para que pueda prepararse de camino al puesto
					player:setDuelWithNpc()
				elseif phase == "nospot" or phase == "timeout" or phase == "left" then
					selfSay(T(player, "gym." .. phase, player:getName()), cid)
					player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "gym." .. phase, player:getName()))
					npcHandler:releaseFocus(cid)
				end
			end
			if phase == "start" or phase == "fight" then
				local duelStatus = player:getDuelWithNpcStatus()
				local monster = npc:getSummons()[1]
				if not monster then
					if pokemons[duelStatus] then
						selfSay(T(player, "gym.choose", pokemons[duelStatus].name))
						npcPosition:getNextPosition(npc:getDirection())
						monster = Game.createMonster(pokemons[duelStatus].name, npcPosition, false, true, pokemons[duelStatus].level, 0)
						if not monster then
							print("WARNING! " .. npc:getName() .. " could not create " .. pokemons[duelStatus].name)
							return true
						end
						npcPosition:sendMagicEffect(balls.pokeball.effectRelease)
						monster:setMaster(npc)
						local health = math.floor(monster:getTotalHealth() * (pokemons[duelStatus].hp or 10))
						monster:setMaxHealth(health)
						monster:setHealth(health)
						if gymSummonDamage then
							gymSummonDamage[monster:getId()] = pokemons[duelStatus].damage or 1.0
						end
						if gymNoExpSummons then
							gymNoExpSummons[monster:getId()] = rematch[cid] -- la revancha no da experiencia
						end
						monster:changeSpeed(-monster:getSpeed() + monster:getTotalSpeed())
						player:increaseDuelWithNpcStatus()
					else
						-- escena de victoria (con la medalla solo la primera vez)
						fight:victory(player, not rematch[cid])
						if rematch[cid] then
							selfSay(T(player, "gym.rematch_won", player:getName()), cid)
							rematch[cid] = nil
						else
							selfSay(T(player, "gym.giovanni.win", player:getName()), cid)
							player:giveQuestPrize(storage)
							if progressionOnBadge then
								progressionOnBadge(player, "earthBadge")
							end
						end
						npcHandler:releaseFocus(cid)
					end
				end
				if hasSummons(player) and hasSummons(npc) then
					monster:selectTarget(player:getSummons()[1])
				end
				local pokeballs = player:getPokeballs()
				local pokemonsAlive = 0
				for i=1, #pokeballs do
					local ball = pokeballs[i]					
					if ball:getSpecialAttribute("pokeHealth") > 0 then
						pokemonsAlive = pokemonsAlive + 1
					end
				end
				if pokemonsAlive == 0 then
					selfSay(T(player, "gym.giovanni.lose", player:getName()), cid)
					npcHandler:releaseFocus(cid)				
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
