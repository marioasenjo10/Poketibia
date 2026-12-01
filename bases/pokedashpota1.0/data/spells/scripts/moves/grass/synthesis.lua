local effect = 342

function onCastSpell(creature, variant)

	local maximumHealth = creature:getTotalHealth()
	local min = maximumHealth*2.0/8.0
	local max = maximumHealth*7.0/8.0
	local heal = math.ceil(math.random(min, max))
	if creature:isPokemon() then
		if creature:getMaster():getVocation():getName() == "Druid" then
			heal = heal * druidHealBuff
		end
	end
	doTargetCombatHealth(0, creature, COMBAT_HEALING, heal, heal, effect)

	return true
end
