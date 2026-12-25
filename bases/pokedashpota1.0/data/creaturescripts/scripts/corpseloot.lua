local stones = {"leaf stone", "boost stone", "water stone", "venom stone", "thunder stone", "rock stone", "punch stone", "fire stone", "ice stone", "cocoon stone", "crystal stone", "darkness stone", "earth stone", "enigma stone", "heart stone", "metal coat", "sun stone", "feather stone", "king's rock stone", "dragon stone"}

local function doSendMultipleEffects(pos, effect, times, interval)
	for i = 1, times do
		addEvent(doSendMagicEffect, i * interval, pos, effect)
	end
	return
end

-- Pasa al jugador el objeto del cadaver TAL CUAL (con sus datos), no uno nuevo con el mismo numero.
-- Es una copia identica que, si no cabe en la mochila, cae al suelo; el del cadaver solo se borra si la copia llega.
local function giveLootItem(player, item)
	local copy = item:clone()
	if not copy then
		return false
	end
	if player:addItemEx(copy, true) ~= RETURNVALUE_NOERROR then
		copy:remove()
		return false
	end
	item:remove()
	return true
end

function onPostDeath(creature, corpse, killer, mostDamage, unjustified, mostDamage_unjustified)
	if not corpse or not creature then
		return true
	end
	if type(corpse) ~= "userdata" then
		return true
	end
	local monsterType = MonsterType(creature:getName())
	if not monsterType or monsterType:getCorpseId() == 0 then
		return true
	end
	if not corpse:isContainer() then
		print("WARNING! Corpse not container, creature " .. creature:getName() .. ".")
		return true
	end
	if not corpse:hasAttribute(ITEM_ATTRIBUTE_CORPSEOWNER) then
		return true
	end
	local owner = corpse:getAttribute(ITEM_ATTRIBUTE_CORPSEOWNER)
	if not owner then
		return true
	end
	local player = Player(owner)
	local explorer = not creature:getMaster() and hasProfession(player, "Explorer")
	local lootBonus = explorer and explorerLootBonus or 0
	-- los shiny salvajes sueltan casi siempre su piedra de evolucion (pokedex.lua: getShinyStoneDrop)
	local stoneId
	if getShinyStoneDrop and not creature:getMaster() then
		local stone, chance = getShinyStoneDrop(creature:getName())
		stoneId = stone and ItemType(stone):getId()
		if stone and math.random() * 100 < chance * (1 + lootBonus) then
			local stoneType = ItemType(stone)
			if stoneType and stoneType:getId() ~= 0 then
				corpse:addItem(stoneType:getId(), 1)
				if player then
					player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "loot.stone", creature:getName(), stone))
				end
			end
		end
	end
	if explorer then
		addExplorerBonusLoot(monsterType, corpse, stoneId)
	end
	local shinyEvoItem = doShinyEvoDrop(creature, corpse, lootBonus)
	if shinyEvoItem then
		doSendMultipleEffects(corpse:getPosition(), 56, 10, 600)
		if player then
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "loot.shiny_orb", creature:getName()))
		end
	end
	-- cartas TCG: van directas al archivador (lib/core/tcgcards.lua)
	if player and player:isPlayer() then
		tcgOnWildDeath(creature, player)
	end
	if player and player:isPlayer() and player:isAutoLooting() then
		local msg = T(player, "loot.auto") .. " "
		local nItems = 0
		local nUnits, nBag = 0, 0
		for i = corpse:getSize() - 1, 0, -1 do
			local item = corpse:getItem(i)				
			if item then
				local itemName = item:getName()
				local itemCount = item:getCount()
				-- al Botin (cantidades, sin limite); lo que lleva datos propios va a la mochila como siempre
				local stored = lootBag and lootBag.deposit(player, item)
				if stored then
					nBag = nBag + 1
					nUnits = nUnits + (ItemType(itemName):isStackable() and itemCount or 1)
				end
				if stored or giveLootItem(player, item) then
					msg = msg .. itemCount .. " " .. TItem(player, itemName) .. ", "
					nItems = nItems + 1
					if isInArray(stones, itemName) then
						doSendMultipleEffects(corpse:getPosition(), 56, 10, 600)
					end
				end
			end
		end
		if nItems >= 1 then
			player:sendTextMessage(MESSAGE_INFO_DESCR, msg:sub(1, -3) .. ".")
		end
		if nBag >= 1 then
			lootBag.notify(player, nUnits)
		end
	end
	return true
end
