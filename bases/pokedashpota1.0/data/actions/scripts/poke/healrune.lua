function onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if not target then
		return false
	end

	if type(target) ~= "userdata" then
		return true
	end

	if not target:isCreature() then
		return true
	end

	if target:isPlayer() then
		player:sendCancelMessage(T(player, "heal.players"))
		return true
	end
	if not target:isPokemon() then
		return false
	end

	if target:isPokemon() and target:getMaster():isDuelingWithNpc() then
		player:sendCancelMessage(T(player, "duel.not_possible"))
		player:getPosition():sendMagicEffect(CONST_ME_POFF)
		return true
	end

	if target:getHealth() >= target:getMaxHealth() then
		player:sendCancelMessage(T(player, "potion.full"))
		return true
	end

	if player:isOnLeague() then
		if not player:canUsePotionOnLeague() then
			player:sendCancelMessage(T(player, "potion.no_more"))
			player:getPosition():sendMagicEffect(CONST_ME_POFF)
			return true
		end
	end

	local maxHealth = target:getMaxHealth()
	local heal = math.floor(maxHealth / 3)
	if player:getVocation():getName() == "Druid" then
		heal = math.floor(heal * druidHealBuff)
	end
	target:addHealth(heal)
	target:getPosition():sendMagicEffect(CONST_ME_MAGIC_GREEN)
	item:remove(1)
	return true
end
