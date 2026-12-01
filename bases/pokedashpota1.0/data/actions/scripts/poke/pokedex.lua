local multiplier = 5 -- how many times more exp than killing the monster the player will get when using dex on it for the first time
local pokedexId = 2263

function Monster.getSummonStatus(self, viewer)
	local output = T(viewer, "sheet.status", self:getName())
	if self:isPokemon() then
		local master = self:getMaster()
		output = output .. T(viewer, "sheet.owner", master:getName())
	end

	local monsterType = MonsterType(self:getName())
	local race = monsterType:getRaceName()
	local race2 = monsterType:getRace2Name()
	local raceName = race
	if race2 ~= "none" then
		raceName = raceName .. "/" .. race2
	end
	output = output .. T(viewer, "sheet.base", raceName, getPokemonRequiredLevel(self:getName()), self:getBoost(), self:getLove())
	output = output .. T(viewer, "sheet.stats", self:getTotalHealth(), self:getTotalMeleeAttack(), self:getTotalMagicAttack(),
		self:getTotalMagicDefense(), self:getTotalDefense())
	local moveList = monsterType:getMoveList()
	if #moveList >= 1 then
		output = output .. T(viewer, "sheet.moves")
		for i = 1, #moveList do
			local move = moveList[i]
			if move then
				output = output .. T(viewer, "sheet.move", moveWords[i], move.name, math.floor(move.speed / 1000))
			else
				break
			end
		end
	end
	local evolutionList = monsterType:getEvolutionList()
	if #evolutionList >= 1 then
		output = output .. T(viewer, "sheet.evolutions")
		for i = 1, #evolutionList do
			local evolution = evolutionList[i]
			local evolutionName = evolution.name
			if evolutionName ~= "" then
				output = output .. T(viewer, "sheet.evolves", evolutionName)
				if evolution.itemName then
					output = output .. T(viewer, "sheet.evolves_with", evolution.count, evolution.itemName)
				end
			end
		end
	else
		output = output .. T(viewer, "sheet.no_evolution")
	end
	if monsterType:isFlyable() > 0 or monsterType:isRideable() > 0 or monsterType:isSurfable() > 0 or monsterType:canTeleport() > 0 or race == "rock" or race2 == "rock" or race == "grass" or race2 == "grass" or race == "ground" or race2 == "ground" or race == "fighting" or race2 == "fighting" or self:getName() == "Ditto" or self:getName() == "Shiny Ditto" then
		output = output .. T(viewer, "sheet.abilities")
		if monsterType:isFlyable() > 0 then 
			output = output .. "\nFly"
		end
		if monsterType:isRideable() > 0 then 
			output = output .. "\nRide"
		end
		if monsterType:isSurfable() > 0 then 
			output = output .. "\nSurf"
		end
		if monsterType:canTeleport() > 0 then 
			output = output .. "\nTeleport"
		end
		if monsterType:getRaceName() == "rock" or monsterType:getRace2Name() == "rock" or monsterType:getRaceName() == "fighting" or monsterType:getRace2Name() == "fighting" then 
			output = output .. "\nRock Smash"
		end
		if monsterType:getRaceName() == "grass" or monsterType:getRace2Name() == "grass" then 
			output = output .. "\nCut"
		end
		if monsterType:getRaceName() == "ground" or monsterType:getRace2Name() == "ground" then 
			output = output .. "\nDig"
		end
		if self:getName() == "Ditto" or self:getName() == "Shiny Ditto" then 
			output = output .. "\nTransform"
		end
	else
		output = output .. T(viewer, "sheet.no_abilities")
	end

	return output
end

function Player.getPokedexStatus(self, firstStorage)
	local output = T(self, "sheet.list", self:getName())
	for i,v in pairs(monstersTable) do
		if self:getStorageValue(firstStorage + i) ~= -1 then
			if i <= 1000 or i > 3000 then
				if monstersTable[i] then
					output = output .. "[" .. i .. "]" .. monstersTable[i] 
					if self:getStorageValue(baseStorageTries + i) > 0 then
						output = output .. " " .. self:getStorageValue(baseStorageTries + i) 
					else
						output = output .. " 0"
					end
					if self:getStorageValue(baseStorageCatches + i) > 0 then
						output = output .. "/" .. self:getStorageValue(baseStorageCatches + i) 
					else
						output = output .. "/0"
					end
					if i <= 1000 then
						if self:getStorageValue(baseStorageTries + 2000 + i) > 0 then
							output = output .. "-" .. self:getStorageValue(baseStorageTries + 2000 + i)
						else
							output = output .. "-0"
						end
						if self:getStorageValue(baseStorageCatches + 2000 + i) > 0 then
							output = output .. "/" .. self:getStorageValue(baseStorageCatches + 2000 + i)
						else
							output = output .. "/0"
						end
					end
					output = output .. "\n"
				end
			end			
		end
	end
	return output
end

-- nombre del Pokemon de un cadaver ("fainted pidgey" -> "pidgey"), como en catch.lua
local function corpseMonsterName(corpse)
	local name = corpse:getName()
	name = string.gsub(name, "the ", "")
	name = string.gsub(name, "remains of", "")
	name = string.gsub(name, " a ", "")
	name = string.gsub(name, " an ", "")
	name = string.gsub(name, "slain ", "")
	name = string.gsub(name, "fainted ", "")
	name = string.gsub(name, "defeated ", "")
	return name
end

-- Pokedex sobre un objeto: un cadaver de Pokemon o una Pokeball tuya (de la mochila o del cinturon).
-- Registra la especie si es nueva y abre su ficha. Devuelve false si el objeto no es ninguno de los dos.
local function useOnItem(player, target)
	local name
	if target.isPokeball and target:isPokeball() then
		name = target:getSpecialAttribute("pokeName")
	elseif ItemType(target:getId()):isCorpse() then
		name = corpseMonsterName(target)
	end
	if not name or name == "" then
		return false
	end
	local monsterType = MonsterType(name)
	local monsterNumber = monsterType and monsterType:dexEntry() or 0
	if monsterNumber == 0 then
		return false
	end
	local storage = baseStorageDex + monsterNumber
	if player:getStorageValue(storage) == -1 then
		local givenExp = monsterType:getExperience() * configManager.getNumber(configKeys.RATE_EXPERIENCE) * multiplier
		player:setStorageValue(storage, 0)
		player:getPosition():sendMagicEffect(329)
		player:addExperience(givenExp, true)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "dex.registered", monsterType:getName()))
	else
		player:getPosition():sendMagicEffect(300)
	end
	if player:isUsingOtClient() then
		player:openPokedex(monsterNumber)
	end
	return true
end

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if not target then return false end

	if type(target) ~= "userdata" then
		return true
	end

	-- sobre un cadaver o una Pokeball: la ficha de ese Pokemon
	if target ~= item and target:isItem() and useOnItem(player, target) then
		return true
	end

	-- con OTClient: sobre ti (o el suelo) se abre la pokedex con la lista
	if player:isUsingOtClient() and (target == item or not target:isCreature() or not target:isMonster()) then
		player:openPokedex()
		return true
	end

	if target ~= item and target:isCreature() ~= true then return false end

	if target:isCreature() then -- check if it is on dex or add to dex
		if not target:isMonster() then
			if player:isUsingOtClient() then
				player:sendPokedexList()
				return true
			end
			local text = player:getPokedexStatus(baseStorageDex)
			if #text >= 1000 then
				player:showTextDialog(pokedexId, string.sub(text, math.floor(#text/2) + 1 , #text))
				player:showTextDialog(pokedexId, string.sub(text, 1 , math.floor(#text/2)))
			else
				player:showTextDialog(pokedexId, text)
			end
			return true 
		end
		local monsterNumber = MonsterType(target:getName()):dexEntry() --target:getMonsterNumber() 
		if monsterNumber == 0 then
			print("WARNING: Monster " .. target:getName() .. " does not have info entry.")
			player:sendCancelMessage(T(player, "no.reported"))			
			return true
		end
		local storage = baseStorageDex + monsterNumber
		if player:getStorageValue(storage) == -1 then -- add to dex	
			local givenExp = target:getExperience() * configManager.getNumber(configKeys.RATE_EXPERIENCE) * multiplier
			player:setStorageValue(storage, 0)
			getPlayerPosition(player):sendMagicEffect(329)
			player:addExperience(givenExp, true)
			if player:isUsingOtClient() then
				player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "dex.registered", target:getName()))
				player:openPokedex(monsterNumber)
			end
		else -- open status of monster
			getPlayerPosition(player):sendMagicEffect(300)
			if player:isUsingOtClient() then
				-- la misma ventana de la pokedex, abierta en este pokemon (salvaje o con dueno)
				player:openPokedex(monsterNumber)
				return true
			end
			local monsterType = MonsterType(target:getName())
			local portraitId = monsterType:portraitId()
			local portraitItemType = ItemType(portraitId)
			if portraitId == 0 or portraitItemType:getId() == 0 then portraitId = pokedexId end
			player:showTextDialog(portraitId, target:getSummonStatus(player))
		end -- add tries after this
--	else -- open dex general dialog
--		player:showTextDialog(pokedexId, player:getPokedexStatus(baseStorageDex))
	end
	return true
end
