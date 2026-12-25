function Player:onBrowseField(position)
	return true
end

function Player:onLook(thing, position, distance)
	local description = T(self, "look.see", thing:getDescription(distance))
	-- el peso no importa en este servidor: se quita del texto
	description = description:gsub("\n?It weighs [%d%.,]+ oz%.", ""):gsub("\n?They weigh [%d%.,]+ oz%.", "")
	if not thing:isItem() and isSummon(thing) then
		local master = thing:getMaster()
		if master:isPlayer() then
			local item = master:getUsingBall()
			local pokeName = item:getSpecialAttribute("pokeName")
			local pokeBoost = item:getSpecialAttribute("pokeBoost") or 0
			local pokeLove = item:getSpecialAttribute("pokeLove") or 0
			if pokeName ~= nil then
				local shownName = pokeName .. ((tonumber(pokeBoost) or 0) > 0 and (" +" .. pokeBoost) or "")
				description = T(self, "look.summon", shownName, master:getName(), pokeBoost, thing:getTotalHealth(), thing:getTotalMeleeAttack(), thing:getTotalMagicAttack(), thing:getTotalMagicDefense(), thing:getTotalDefense(), pokeLove)
			end
		end
	end
	if thing:isItem() and thing:isPokeball() then
		local pokeName = thing:getSpecialAttribute("pokeName")
		local pokeBoost = thing:getSpecialAttribute("pokeBoost") or 0
		local pokeLove = thing:getSpecialAttribute("pokeLove") or 0
		local ownerName = thing:getSpecialAttribute("owner")
		local pokeHealth = tonumber(thing:getSpecialAttribute("pokeHealth")) or 0
		local healthStr = ""
		if ownerName then
			healthStr = T(self, "look.owner", ownerName)
		end
		if pokeHealth <= 0 then
			healthStr = T(self, "look.fainted")
		end
		if pokeName ~= nil and healthStr ~= nil then
			description = T(self, "look.ball", description, pokeName, getPokemonRequiredLevel(pokeName), pokeBoost, healthStr)
		end
		-- runas de la Pokeball (lib/core/runes.lua)
		if pokeName and describeBallRunes then
			local runes = describeBallRunes(thing, self)
			if #runes > 0 then
				description = description .. T(self, "look.runes", table.concat(runes, ", "))
			end
		end
	end
	-- orbe de evolucion shiny: a que shiny evoluciona (lib/core/shinyevolution.lua)
	if thing:isItem() and isShinyOrb and isShinyOrb(thing:getId()) then
		local evoTarget = getShinyEvoTarget(thing)
		if evoTarget then
			description = description .. T(self, "look.orb", evoTarget, getPokemonRequiredLevel(evoTarget))
		end
	end
	-- runa suelta: que es y como se usa
	if thing:isItem() and getRuneTypeByItemId and getRuneTypeByItemId(thing:getId()) then
		local key = getRuneTypeByItemId(thing:getId())
		local tier = tonumber(thing:getSpecialAttribute("runeTier")) or 1
		description = T(self, "look.rune", runeLabel(key, tier, self), runeEffectText(key, tier, self), RUNE_MAX_PER_BALL)
	end
	if thing:isPlayer() and thing ~= self then
		if thing:getAccountType() == ACCOUNT_TYPE_TUTOR then
			if thing:getSex() == PLAYERSEX_MALE then
				description = string.format("%s He is a Tutor.", description)
			else
				description = string.format("%s She is a Tutor.", description)
			end
		end
	end
	if thing:isPlayer() and thing == self then
		if thing:getAccountType() == ACCOUNT_TYPE_TUTOR then
			description = string.format("%s You are a Tutor.", description)
		end
	end
	if self:getGroup():getAccess() then
		if thing:isItem() then
			description = string.format("%s\nItem ID: %d", description, thing:getId())

			local actionId = thing:getActionId()
			if actionId ~= 0 then
				description = string.format("%s, Action ID: %d", description, actionId)
			end

			local uniqueId = thing:getAttribute(ITEM_ATTRIBUTE_UNIQUEID)
			if uniqueId > 0 and uniqueId < 65536 then
				description = string.format("%s, Unique ID: %d", description, uniqueId)
			end

			local itemType = thing:getType()
			local transformEquipId = itemType:getTransformEquipId()
			local transformDeEquipId = itemType:getTransformDeEquipId()
			if transformEquipId ~= 0 then
				description = string.format("%s\nTransforms to: %d (onEquip)", description, transformEquipId)
			elseif transformDeEquipId ~= 0 then
				description = string.format("%s\nTransforms to: %d (onDeEquip)", description, transformDeEquipId)
			end

			local decayId = itemType:getDecayId()
			if decayId ~= -1 then
				description = string.format("%s\nDecays to: %d", description, decayId)
			end
		elseif thing:isCreature() then
			local str = "%s\nHealth: %d / %d"
			if thing:getMaxMana() > 0 then
				str = string.format("%s, Mana: %d / %d", str, thing:getMana(), thing:getMaxMana())
			end
			description = string.format(str, description, thing:getHealth(), thing:getMaxHealth()) .. "."
		end

		if thing:isCreature() then
			if thing:isPlayer() then
				description = string.format("%s\nIP: %s.", description, Game.convertIpToString(thing:getIp()))
			end
		end
	end
	if self:getAccountType() >= ACCOUNT_TYPE_TUTOR then
		local position = thing:getPosition()
		description = string.format(
			"%s\nPosition: %d, %d, %d",
			description, position.x, position.y, position.z
		)
	end
	self:sendTextMessage(MESSAGE_INFO_DESCR, description)
end

function Player:onLookInBattleList(creature, distance)
	local description = T(self, "look.see", creature:getDescription(distance))
	if isSummon(creature) then
		local master = creature:getMaster()
		local ball = master:isPlayer() and master:getUsingBall()
		local pokeName = ball and ball:getSpecialAttribute("pokeName")
		if pokeName then
			local boost = tonumber(ball:getSpecialAttribute("pokeBoost")) or 0
			description = T(self, "look.see", pokeName .. (boost > 0 and (" +" .. boost) or ""))
		end
		description = T(self, "look.battle_owner", description, master:getName())
	end
	if self:getGroup():getAccess() then
		local str = "%s\nHealth: %d / %d"
		if creature:getMaxMana() > 0 then
			str = string.format("%s, Mana: %d / %d", str, creature:getMana(), creature:getMaxMana())
		end
		description = string.format(str, description, creature:getHealth(), creature:getMaxHealth()) .. "."

		local position = creature:getPosition()
		description = string.format(
			"%s\nPosition: %d, %d, %d",
			description, position.x, position.y, position.z
		)

		if creature:isPlayer() then
			description = string.format("%s\nIP: %s", description, Game.convertIpToString(creature:getIp()))
		end
	end
	self:sendTextMessage(MESSAGE_INFO_DESCR, description)
end

function Player:onLookInTrade(partner, item, distance)
	local description = T(self, "look.see", item:getDescription(distance))
	if item:isPokeball() then
		local pokeName = item:getSpecialAttribute("pokeName")
		local pokeBoost = item:getSpecialAttribute("pokeBoost") or 0
		local pokeLove = item:getSpecialAttribute("pokeLove") or 0
		local pokeHealth = tonumber(item:getSpecialAttribute("pokeHealth"))
		local healthStr = ""
		if pokeHealth <= 0 then
			healthStr = T(self, "look.fainted")
		end
		if pokeName ~= nil and healthStr ~= nil then
			description = T(self, "look.ball_love", description, pokeName, getPokemonRequiredLevel(pokeName), pokeBoost, pokeLove, healthStr)
		end
	end
	self:sendTextMessage(MESSAGE_INFO_DESCR, description)
end

function Player:onLookInShop(itemType, count)
	return true
end

-- el cinturon pokemon: su casilla del equipo o una ventana suya abierta
local function isPokemonBeltPosition(player, position)
	if position.x ~= 65535 then
		return false
	end
	if position.y == pokemonBeltSlot then
		return player:getPokemonBelt() ~= nil
	end
	if position.y >= 64 then
		local container = player:getContainerById(position.y - 64)
		return container ~= nil and container:getId() == pokemonBelt
	end
	return false
end

-- el inicial de cada jugador: no se vende (pokemarket.lua), ni se intercambia, ni se tira
local function isStarterBall(item)
	return item:isPokeball() and item:getSpecialAttribute("pokeStarter") == 1
end

function Player:onMoveItem(item, count, fromPosition, toPosition, fromCylinder, toCylinder)
	-- cinturon pokemon: no se quita y solo admite pokeballs
	if item:getId() == pokemonBelt then
		self:sendCancelMessage(T(self, "no.generic"))
		return false
	end
	if isPokemonBeltPosition(self, toPosition) and not item:isPokeball() then
		self:sendCancelMessage(T(self, "move_item.belt_only"))
		return false
	end
	-- el Pokemon inicial (marca pokeStarter, la pone Oak en progression.lua) no cambia de dueno: solo cinturon, PC
	-- o casilla de municion; nada de dejarlo en el suelo ni en bolsas de fuera para que lo coja otro
	if isStarterBall(item) and not isPokemonBeltPosition(self, toPosition)
		and not (toPosition.x == 65535 and toPosition.y == CONST_SLOT_AMMO) then
		self:sendCancelMessage(T(self, "starter.bound"))
		return false
	end
	-- y las pokeballs solo van en el Trainer Belt o en el PC: ni en la mochila ni en otras
	-- bolsas que lleve encima (la casilla de municion se sigue permitiendo, la usa el sistema)
	if item:isPokeball() and toPosition.x == 65535 and not isPokemonBeltPosition(self, toPosition) then
		local carried = false
		if toPosition.y >= 64 then
			local container = self:getContainerById(toPosition.y - 64)
			local top = container and container:getTopParent()
			carried = top ~= nil and top.isPlayer ~= nil and top:isPlayer()
		elseif toPosition.y ~= CONST_SLOT_AMMO then
			carried = true
		end
		if carried then
			self:sendCancelMessage(T(self, "move_item.belt_or_pc"))
			return false
		end
	end
	if item:getId() == 2270 or item:getId() == 2263 or item:getId() == 8922 then self:sendCancelMessage(T(self, "no.generic")) return false end
	-- la bici es fija: ni se saca de su casilla ni se pone otra cosa en ella (lib/core/bike.lua)
	-- igual el archivador de cartas en la casilla de la cabeza (lib/core/tcgcards.lua)
	if item:getId() == BIKE_ID or item:getId() == TCG_BINDER_ITEM
		or (toPosition.x == 65535 and (toPosition.y == CONST_SLOT_LEGS or toPosition.y == CONST_SLOT_HEAD)) then
		self:sendCancelMessage(T(self, "no.generic"))
		return false
	end
	if item:getId() == 26749 then
		print("WARNING! Player " .. self:getName() .. " moving ancient stone!")
	end
	if item:isPokeball() and ((fromPosition.x == 65535 and fromPosition.y == 10) or (toPosition.x == 65535 and toPosition.y == 10)) then 
		if self:getStorageValue(storageFly) == 1 then
			self:sendCancelMessage(T(self, "no.while_fly"))
			return false
		end
		if self:getStorageValue(storageSurf) > 0 then
			self:sendCancelMessage(T(self, "no.while_surf"))
			return false
		end
		if self:getStorageValue(storageRide) > 0 then
			self:sendCancelMessage(T(self, "no.while_ride"))
			return false
		end
		local summon = self:getSummon()
		if summon and summon:isEvolving() then
			self:sendCancelMessage(T(self, "move_item.evolving"))
			return false
		end
	end
	if fromPosition.x == 65535 and fromPosition.y == 10 and item:isPokeball() then
		local pokeName = item:getSpecialAttribute("pokeName")
		local monsterType = MonsterType(pokeName)
		local portraitId = monsterType:portraitId()
		if portraitId == 0 then return true end
		local putPortrait = self:removeItem(portraitId)
		if not putPortrait then
			print("WARNING! Problem on remove portrait player events " .. pokeName .. " player " .. self:getName())
		end	
	end

	if self:isDuelingWithNpc() and item:isPokeball() and toPosition.x == 65535 and fromPosition.x ~= 65535 then
		self:sendCancelMessage(T(self, "duel.not_possible"))
		return false
	end

--	if toPosition.x ~= 65535 or (toPosition.x == 65535 and toPosition.y ~= 64 and toPosition.y ~= 3 and toPosition.y ~= 10) then
		if item:isPokeball() then
			local isBallBeingUsed = item:getSpecialAttribute("isBeingUsed")
			if isBallBeingUsed and isBallBeingUsed == 1 then
				self:sendCancelMessage(T(self, "move_item.using_pokemon"))
				return false
			end
		elseif item:isContainer() then
			local balls = item:getPokeballs()
			for i = 1, #balls do
				local isBallBeingUsed = balls[i]:getSpecialAttribute("isBeingUsed")
				if isBallBeingUsed and isBallBeingUsed == 1 then
					self:sendCancelMessage(T(self, "move_item.using_pokemon"))
					return false
				end
			end
		end
--	end

	return true
end

function Player:onItemMoved(item, count, fromPosition, toPosition, fromCylinder, toCylinder)
	if item:isPokeball() or item:isContainer() then
		self:refreshPokemonBar({}, {})
	end
	-- iconos de las pokeballs y cantidades al momento (si no, hasta un segundo sin dibujo)
	self:sendPokeballIcons()
	self:sendItemCounts()
end

function Player:onMoveCreature(creature, fromPosition, toPosition)
	return true
end

function Player:onTurn(direction)
	if hasSummons(self) then
		local summon = self:getSummons()[1]
		local summonDirection = summon:getDirection()
		if summonDirection == direction then return true end
--		local msg = summon:getName() .. "! Turn to "
--		if direction == 0 then msg = msg .. "north." end
--		if direction == 1 then msg = msg .. "east." end
--		if direction == 2 then msg = msg .. "south." end
--		if direction == 3 then msg = msg .. "west." end
		summon:setDirection(direction)
		summon:setIdle(6000)
--		self:say(msg, TALKTYPE_SAY)
	end
	return true
end

function Player:onTradeRequest(target, item)
	if item:getId() == BIKE_ID or item:getId() == TCG_BINDER_ITEM then
		self:sendCancelMessage(T(self, "no.generic"))
		return false
	end
	if isStarterBall(item) then
		self:sendCancelMessage(T(self, "starter.bound"))
		return false
	end
	if self:isDuelingWithNpc() and item:isPokeball() then
		self:sendCancelMessage(T(self, "duel.not_possible"))
		return false
	end
	if item:isPokeball() then
		if item:isBeingUsed() then
			self:sendCancelMessage(T(self, "move_item.using_ball"))
			return false
		end
	end
	if item:isContainer() then
		local pokeballs = item:getPokeballs()
		for i = 1, #pokeballs do
			if isStarterBall(pokeballs[i]) then
				self:sendCancelMessage(T(self, "starter.bound"))
				return false
			end
			if pokeballs[i]:isBeingUsed() then
				self:sendCancelMessage(T(self, "move_item.using_ball"))
				return false
			end
		end
	end
	return true
end

-- Tras un intercambio las Pokeballs recibidas acaban en la mochila, donde no se pueden usar ni
-- mover: se llevan al Trainer Belt si hay hueco y si no al PC.
local function storeTradedPokeballs(playerId)
	local player = Player(playerId)
	if not player then
		return
	end
	local backpack = player:getSlotItem(CONST_SLOT_BACKPACK)
	if not backpack or not backpack:isContainer() then
		return
	end
	local inBackpack = backpack:getPokeballs()
	if #inBackpack == 0 then
		return
	end
	local belt = player:getPokemonBelt()
	local toPc = 0
	for i = #inBackpack, 1, -1 do
		local ball = inBackpack[i]
		-- (no se mira lo que devuelve moveTo: en este ejecutable puede ser nil aunque se mueva)
		if belt and belt:getEmptySlots() > 0 then
			ball:moveTo(belt)
		elseif pokePcMoveInto and pokePcMoveInto(ball, player:getInbox()) then
			toPc = toPc + 1
		end
	end
	if toPc > 0 then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "trade.belt_full", toPc))
	end
	player:refreshPokemonBar({}, {})
end

function Player:onTradeAccept(target, item, targetItem)
	self:refreshPokemonBar({}, {})
	target:refreshPokemonBar({}, {})
	-- el intercambio se hace justo despues de este evento (cuando aceptan los dos)
	addEvent(storeTradedPokeballs, 100, self:getId())
	addEvent(storeTradedPokeballs, 100, target:getId())
	return true
end

local soulCondition = Condition(CONDITION_SOUL, CONDITIONID_DEFAULT)
soulCondition:setTicks(4 * 60 * 1000)
soulCondition:setParameter(CONDITION_PARAM_SOULGAIN, 1)

local function useStamina(player)
	local staminaMinutes = player:getStamina()
	if staminaMinutes == 0 then
		return
	end

	local playerId = player:getId()
	local currentTime = os.time()
	if nextUseStaminaTime[playerId] == nil then
		return
	end
	local timePassed = currentTime - nextUseStaminaTime[playerId]
	if timePassed <= 0 then
		return
	end

	if timePassed > 60 then
		if staminaMinutes > 2 then
			staminaMinutes = staminaMinutes - 2
		else
			staminaMinutes = 0
		end
		nextUseStaminaTime[playerId] = currentTime + 120
	else
		staminaMinutes = staminaMinutes - 1
		nextUseStaminaTime[playerId] = currentTime + 60
	end
	player:setStamina(staminaMinutes)
end

function Player:onGainExperience(source, exp, rawExp)
	if not source then
		-- experiencia sin criatura (capturas, recompensas de tareas): tambien respeta el tope
		if progressionCapExperience then
			exp = progressionCapExperience(self, exp)
		end
		return exp
	end

	if gymNoExpSummons and source:isMonster() and gymNoExpSummons[source:getId()] then
		return 0
	end

	-- Soul regeneration
	local vocation = self:getVocation()
	if self:getSoul() < vocation:getMaxSoul() and exp >= self:getLevel() then
		soulCondition:setParameter(CONDITION_PARAM_SOULTICKS, vocation:getSoulGainTicks() * 1000)
		self:addCondition(soulCondition)
	end

	-- los salvajes dan una cantidad fija por tier por el multiplicador del nivel (lib/core/experience.lua).
	-- El motor manda en exp la experiencia base repartida segun el dano hecho: esa parte se respeta.
	local monsterType = source:isMonster() and not source:getMaster() and MonsterType(source:getName())
	local baseExp = monsterType and monsterType:getExperience() or 0
	if baseExp > 0 then
		exp = getWildExp(self:getLevel(), source:getName(), baseExp) * (exp / baseExp)
	else
		exp = exp * getServerExpRate(self:getLevel())
	end

	-- Stamina modifier
	if configManager.getBoolean(configKeys.STAMINA_SYSTEM) then
		useStamina(self)

		local staminaMinutes = self:getStamina()
		if staminaMinutes > 2400 and self:isPremium() then
			exp = exp * 1.5
		elseif staminaMinutes <= 840 then
			exp = exp * 0.5
		end
	end

	-- Update questlog
	if exp + self:getExperience() >= getNeededExp(self:getLevel() + 1) then
		self:updateQuestLog()
	end

	-- runa de experiencia del Pokemon que esta fuera (lib/core/runes.lua)
	if getSummonRuneBonus then
		local summon = self:getSummons()[1]
		if summon then
			exp = exp * (1 + getSummonRuneBonus(summon, "exp"))
		end
	end

	-- Vocation buff
	if vocation:getName() == "Explorer" then
		exp = exp * explorerExperienceBuff
	end

	-- Tope de nivel hasta ganar la medalla del gimnasio que toca (progresion por gimnasios)
	if progressionCapExperience then
		exp = progressionCapExperience(self, exp)
	end

	return exp
end

function Player:onLoseExperience(exp)
	return exp
end

function Player:onGainSkillTries(skill, tries)
	if APPLY_SKILL_MULTIPLIER == false then
		return tries
	end

	if skill == SKILL_MAGLEVEL then
		return tries * configManager.getNumber(configKeys.RATE_MAGIC)
	end
	return tries * configManager.getNumber(configKeys.RATE_SKILL)
end
