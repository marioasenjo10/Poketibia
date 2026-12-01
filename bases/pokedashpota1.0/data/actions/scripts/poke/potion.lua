-- heal = vida que cura la pocion en total (repartida en los ticks). Es una cantidad fija: la vida del
-- Pokemon crece con el nivel del entrenador, asi que cada pocion se va quedando corta. Orientativo:
--   Small    ~40 % a nivel 10, ~16 % a nivel 50
--   Great    ~35 % a nivel 30, ~30 % a nivel 50
--   Ultra    ~50 % a nivel 70-80
-- percent = % de la vida maxima (solo la Ultimate)
local potions = {
	[27642] = {name = "Small Potion", level = 0, heal = 700},
	[27643] = {name = "Great Potion", level = 20, heal = 1400},
	[27641] = {name = "Ultra Potion", level = 50, heal = 2700},
	[27647] = {name = "Hyper Potion", level = 80, heal = 4200},
	[27646] = {name = "Ultimate Potion", level = 100, percent = 100}
}

local function getHealPerTick(potion, maxHealth, player)
	local total = potion.heal or maxHealth * potion.percent / 100
	if hasProfession(player, "Druid") then
		total = total * druidPotionBuff
	end
	return math.max(1, math.ceil(total / healingTicksTotal))
end

local healingTicks = 5
healingTicksTotal = healingTicks
local healingInterval = 2000

local function findHealingBall(container, token)
	for slot = 0, container:getSize() - 1 do
		local item = container:getItem(slot)
		if item then
			if item:isPokeball() and item:getSpecialAttribute("potionHealingToken") == token then
				return item
			end
			if item:isContainer() then
				local ball = findHealingBall(item, token)
				if ball then
					return ball
				end
			end
		end
	end
	return nil
end

-- en todo lo que lleva: cinturon, mochila y la que tenga en la mano
local function getPlayerHealingBall(player, token)
	for _, ball in ipairs(player:getPokeballs()) do
		if ball:getSpecialAttribute("potionHealingToken") == token then
			return ball
		end
	end
	local backpack = player:getSlotItem(CONST_SLOT_BACKPACK)
	return backpack and findHealingBall(backpack, token) or nil
end

local function clearBallHealing(ball)
	ball:setSpecialAttribute("potionHealingToken", 0)
	ball:setSpecialAttribute("potionHealingTicks", 0)
	ball:setSpecialAttribute("potionHealingAmount", 0)
	ball:setSpecialAttribute("potionHealingExpires", 0)
end

local function getBallMaxHealth(player, ball)
	local name = ball:getSpecialAttribute("pokeName")
	if not name then
		return 0
	end

	local monsterType = MonsterType(name)
	if not monsterType then
		return 0
	end
	local baseHealth = monsterType:getMaxHealth()
	local boost = ball:getSpecialAttribute("pokeBoost") or 0
	local love = ball:getSpecialAttribute("pokeLove") or 0
	if baseHealth <= 0 then
		return 0
	end
	return math.floor(baseHealth * statusGainFormula(player:getLevel(), 0, boost, love) * getPokemonShinyStatMultiplier(name))
end

-- vida maxima sobre la que esta apuntada la vida de la ball: la que tenia al guardarlo (con runas, Knight...)
local function getHealingMaxHealth(player, ball)
	local stored = tonumber(ball:getSpecialAttribute("pokeMaxHealth")) or 0
	if stored > 0 then
		return stored
	end
	return getBallMaxHealth(player, ball)
end

-- La cura va SIEMPRE apuntada en la ball. En cada latido cura al Pokemon si esta fuera, o a la ball si esta
-- guardado: asi sigue aunque se guarde o se saque a mitad (Mario, 1/12).
local function applyBallHealingTick(playerId, token)
	local player = Player(playerId)
	if not player then
		return
	end

	local ball = getPlayerHealingBall(player, token)
	if not ball then
		return
	end

	local ticks = ball:getSpecialAttribute("potionHealingTicks") or 0
	local amount = ball:getSpecialAttribute("potionHealingAmount") or 0
	if ticks <= 0 then
		clearBallHealing(ball)
		return
	end

	if ball:getSpecialAttribute("isBeingUsed") == 1 then
		local summon = player:getSummons()[1]
		if not summon or summon:getHealth() <= 0 then
			clearBallHealing(ball)
			return
		end
		summon:addHealth(amount)
		summon:getPosition():sendMagicEffect(CONST_ME_MAGIC_GREEN)
	else
		local health = ball:getSpecialAttribute("pokeHealth") or 0
		local maxHealth = getHealingMaxHealth(player, ball)
		-- debilitado: la cura se pierde (hay que revivirlo)
		if health <= 0 then
			clearBallHealing(ball)
			return
		end
		if health < maxHealth then
			ball:setSpecialAttribute("pokeHealth", math.min(health + amount, maxHealth))
			player:refreshPokemonBar({}, {})
			player:getPosition():sendMagicEffect(CONST_ME_MAGIC_GREEN)
		end
	end

	ticks = ticks - 1
	ball:setSpecialAttribute("potionHealingTicks", ticks)
	if ticks == 0 then
		clearBallHealing(ball)
		return
	end

	ball:setSpecialAttribute("potionHealingExpires", os.time() + math.ceil(ticks * healingInterval / 1000) + 2)
	addEvent(applyBallHealingTick, healingInterval, playerId, token)
end

local function isBallHealing(ball)
	local ticks = ball:getSpecialAttribute("potionHealingTicks") or 0
	local expires = ball:getSpecialAttribute("potionHealingExpires") or 0
	return ticks > 0 and expires > os.time()
end

local function startBallHealing(player, ball, healPerTick)
	clearBallHealing(ball)
	_G.ballHealingCounter = (_G.ballHealingCounter or 0) + 1
	local token = tostring(player:getGuid()) .. ":" .. tostring(os.time()) .. ":" .. tostring(_G.ballHealingCounter)
	ball:setSpecialAttribute("potionHealingToken", token)
	ball:setSpecialAttribute("potionHealingTicks", healingTicks)
	ball:setSpecialAttribute("potionHealingAmount", healPerTick)
	ball:setSpecialAttribute("potionHealingExpires", os.time() + math.ceil(healingTicks * healingInterval / 1000) + 2)
	addEvent(applyBallHealingTick, healingInterval, player:getId(), token)
end

-- en la Liga hay 25 pociones por intento. canUsePotionOnLeague descuenta una: se llama solo cuando ya se ha
-- comprobado todo y la pocion va a curar
local function takeLeaguePotion(player)
	if player:isOnLeague() and not player:canUsePotionOnLeague() then
		player:sendCancelMessage(T(player, "potion.no_more"))
		return false
	end
	return true
end

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local potion = potions[item:getId()]
	if not potion or not target or type(target) ~= "userdata" then
		return true
	end

	if player:getLevel() < potion.level then
		player:sendCancelMessage(T(player, "potion.level", potion.level, potion.name))
		return true
	end

	if player:isDuelingWithNpc() then
		player:sendCancelMessage(T(player, "duel.not_possible"))
		return true
	end

	if target:isCreature() then
		if not target:isPokemon() then
			player:sendCancelMessage(T(player, "potion.only_pokemon"))
			return true
		end

		local master = target:getMaster()
		if master ~= player then
			player:sendCancelMessage(T(player, "potion.only_own"))
			return true
		end
		if target:getHealth() <= 0 then
			player:sendCancelMessage(T(player, "potion.revive_first"))
			return true
		end
		if target:getHealth() >= target:getMaxHealth() then
			player:sendCancelMessage(T(player, "potion.full"))
			return true
		end
		local ball = player:getUsingBall()
		if not ball then
			player:sendCancelMessage(T(player, "potion.ball_invalid"))
			return true
		end
		if isBallHealing(ball) or target:getCondition(CONDITION_REGENERATION, CONDITIONID_DEFAULT)
			or target:getCondition(CONDITION_REGENERATION, CONDITIONID_COMBAT) then
			player:sendCancelMessage(T(player, "potion.recovering"))
			return true
		end

		if not takeLeaguePotion(player) then
			return true
		end

		startBallHealing(player, ball, getHealPerTick(potion, target:getMaxHealth(), player))
		target:getPosition():sendMagicEffect(CONST_ME_MAGIC_GREEN)
	elseif target:isItem() and target:isPokeball() then
		if target:getTopParent() ~= player then
			player:sendCancelMessage(T(player, "potion.ball_inventory"))
			return true
		end
		if not target:getSpecialAttribute("pokeName") then
			player:sendCancelMessage(T(player, "potion.ball_empty"))
			return true
		end
		if target:getSpecialAttribute("isBeingUsed") == 1 then
			player:sendCancelMessage(T(player, "potion.on_summon"))
			return true
		end

		local health = target:getSpecialAttribute("pokeHealth") or 0
		local maxHealth = getHealingMaxHealth(player, target)
		if maxHealth <= 0 then
			player:sendCancelMessage(T(player, "potion.ball_invalid"))
			return true
		end
		if health <= 0 then
			player:sendCancelMessage(T(player, "potion.revive_first"))
			return true
		end
		if maxHealth <= health then
			player:sendCancelMessage(T(player, "potion.ball_full"))
			return true
		end

		if isBallHealing(target) then
			player:sendCancelMessage(T(player, "potion.ball_recovering"))
			return true
		end
		if not takeLeaguePotion(player) then
			return true
		end
		startBallHealing(player, target, getHealPerTick(potion, maxHealth, player))
		player:getPosition():sendMagicEffect(CONST_ME_MAGIC_GREEN)
	else
		player:sendCancelMessage(T(player, "potion.target"))
		return true
	end

	item:remove(1)
	return true
end
