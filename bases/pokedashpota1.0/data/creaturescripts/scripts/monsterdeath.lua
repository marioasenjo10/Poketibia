local conditionsToClear = {
	CONDITION_POISON,
	CONDITION_PARALYZE,
	CONDITION_SLEEP,
	CONDITION_DRUNK
}

function onDeath(creature, corpse, killer, mostDamageKiller, unjustified, mostDamageUnjustified)
	for _, condition in ipairs(conditionsToClear) do
		creature:removeCondition(condition)
	end

    local player = creature:getMaster()
    if player then
	-- si muere a mitad de evolucion no se queda la marca puesta (bloqueaba volver a sacar/evolucionar)
	if player:isPlayer() and player:getStorageValue(storageEvolving) == 1 then
		player:setStorageValue(storageEvolving, -1)
	end
	local item = player:getUsingBall()
	if item then
        	item:setSpecialAttribute("pokeHealth", 0)
       		player:sendCancelMessage(T(player, "summon.fainted"))
		creature:unregisterEvent("MonsterDeath")
		player:say("Thanks, " .. creature:getName() .. "!", TALKTYPE_MONSTER_SAY)
		item:setSpecialAttribute("isBeingUsed", 0)
		pauseMoveCooldowns(item)
		player:sendExtendedOpcode(70, "")
		player:refreshPokemonBar({}, {})
	end
    end
    return true
end
