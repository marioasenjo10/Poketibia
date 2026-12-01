-- Orbe de evolucion shiny (uno por Pokemon, 46008+; 46001-46007 los compartidos de antes): ver
-- data/lib/core/shinyevolution.lua. Se usa con tu Pokemon fuera.
function onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local evoTarget = getShinyEvoTarget(item)
	if not evoTarget then
		player:sendCancelMessage(T(player, "orb.empty"))
		return true
	end

	local summon = player:getSummon()
	if not summon then
		player:sendCancelMessage(T(player, "orb.send_out"))
		return true
	end
	-- se puede usar directamente o "usar con" sobre tu Pokemon
	if target and target ~= item and target.isCreature and target:isCreature() and target ~= summon then
		player:sendCancelMessage(T(player, "evo.only_own"))
		return true
	end

	if summon:isEvolving() then
		player:sendCancelMessage(T(player, "evo.already"))
		return true
	end

	local ball = player:getUsingBall()
	if not ball then return true end

	local dittoTime = ball:getSpecialAttribute("dittoTime")
	if dittoTime and os.time() < dittoTime then
		player:sendCancelMessage(T(player, "evo.transformed"))
		return true
	end

	local monsterType = MonsterType(summon:getName())
	local canEvolve = false
	if monsterType then
		for _, evolution in ipairs(monsterType:getEvolutionList()) do
			if evolution.name == evoTarget then
				canEvolve = true
				break
			end
		end
	end
	if not canEvolve then
		player:sendCancelMessage(T(player, "orb.wrong", evoTarget))
		return true
	end

	local requiredLevel = getPokemonRequiredLevel(evoTarget)
	if player:getLevel() < requiredLevel then
		player:sendCancelMessage(T(player, "evo.need_level", requiredLevel, evoTarget))
		return true
	end

	item:remove(1)
	doEvolveSummon(summon:getId(), evoTarget, false)
	return true
end
