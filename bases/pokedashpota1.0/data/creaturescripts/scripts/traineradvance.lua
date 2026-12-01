-- Los guardados tambien: la Pokebar y el PC ensenan la vida que se apunto al guardarlos, que era la del
-- nivel anterior. Se pone al dia el maximo con el mismo porcentaje de vida (al sacarlos se recalcula).
local function updateStoredPokemon(player, oldLevel, newLevel)
	for _, ball in ipairs(player:getPokeballs()) do
		local storedMax = tonumber(ball:getSpecialAttribute("pokeMaxHealth")) or 0
		if storedMax > 0 and (ball:getSpecialAttribute("isBeingUsed") or 0) ~= 1 then
			local boost = tonumber(ball:getSpecialAttribute("pokeBoost")) or 0
			local love = tonumber(ball:getSpecialAttribute("pokeLove")) or 0
			local newMax = math.floor(storedMax * statusGainFormula(newLevel, 0, boost, love)
				/ statusGainFormula(oldLevel, 0, boost, love))
			local health = tonumber(ball:getSpecialAttribute("pokeHealth")) or 0
			ball:setSpecialAttribute("pokeMaxHealth", newMax)
			-- debilitado (0) y "lleno" (fullPokeHealth) se quedan como estan
			if health > 0 and health <= storedMax then
				ball:setSpecialAttribute("pokeHealth", math.max(1, math.floor(health * newMax / storedMax)))
			end
		end
	end
end

-- Estilo Poke Alliance: al subir de nivel el entrenador, su pokemon se hace mas fuerte al momento
function onAdvance(player, skill, oldLevel, newLevel)
	if skill == SKILL_LEVEL then
		-- premios por nivel (lib/core/milestones.lua)
		player:checkLevelMilestones(newLevel)
		updateStoredPokemon(player, oldLevel, newLevel)
		player:refreshPokemonBar({}, {})
	end
	if skill ~= SKILL_LEVEL or not hasSummons(player) then
		return true
	end
	local summon = player:getSummon()
	if summon and summon:isPokemon() then
		summon:setMaxHealth(summon:getTotalHealth())
		-- al subir de nivel el Pokemon activo se cura del todo (ayuda mucho al principio)
		summon:addHealth(summon:getMaxHealth() - summon:getHealth())
		local ball = player:getUsingBall()
		if ball and ball:isPokeball() then
			ball:setSpecialAttribute("pokeHealth", summon:getHealth())
			ball:setSpecialAttribute("pokeMaxHealth", summon:getMaxHealth())
		end
		player:refreshPokemonBar({}, {})
		summon:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
	end
	return true
end
