function onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if not hasSummons(player) then
		player:sendCancelMessage(T(player, "evo.need_summon"))
		return true
	end

	if not target:isCreature() then
		player:sendCancelMessage(T(player, "evo.only_summon"))
		return true
	end

	if target:isCreature() then
		if target:isPlayer() then
			player:sendCancelMessage(T(player, "evo.only_summon"))
			return true
		elseif target ~= player:getSummon() then 
			player:sendCancelMessage(T(player, "evo.only_own"))
			return true
		end
	end

	if target:isEvolving() then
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
	
	local summonName = target:getName()
	local monsterType = MonsterType(summonName)
	if not monsterType then
		print("WARNING! Monster " .. summonName .. " with bug on evolution!")
		player:sendCancelMessage(T(player, "no.reported"))
		return true
	end
	local evolutionList = monsterType:getEvolutionList()
	if #evolutionList >= 1 then
		for i = 1, #evolutionList do
			local evolution = evolutionList[i]
			local evolutionName = evolution.name
			if evolutionName ~= "" then
				local itemType = ItemType(evolution.itemName)
				if itemType and itemType:getId() == item:getId() then
					if shinyEvoByTarget[evolutionName] then
						player:sendTextMessage(MESSAGE_STATUS_SMALL, T(player, "evo.shiny_orb", evolutionName))
						return true
					end
					local requiredLevel = getPokemonRequiredLevel(evolutionName)
					if player:getLevel() < requiredLevel then
						player:sendCancelMessage(T(player, "evo.need_level", requiredLevel, evolutionName))
						return true
					end
					local isAncient = false
					if item:getName() == "unique ancient stone" then
						if player:getStorageValue(storageEvolutionAncient) > 0 then
							player:sendCancelMessage(T(player, "evo.one_ancient"))
							return true
						else
							isAncient = true						
						end
					end
					if player:removeItem(itemType:getId(), evolution.count) then
						doEvolveSummon(target:getId(), evolutionName, isAncient)
						return true
					else
						player:sendCancelMessage(T(player, "evo.no_items"))
						return true
					end
				end
			end
		end
	else
		player:sendCancelMessage(T(player, "evo.cannot"))
		return true
	end
	return false
end
