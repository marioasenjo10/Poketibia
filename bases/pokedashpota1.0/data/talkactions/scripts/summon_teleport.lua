local delay = 10*60
local availableCities = 59

function onSay(player, words, param)
	if param == "" then
		local msg = T(player, "tp.cities")
		for i = 1, availableCities do
			local town = Town(i)
			if town then
				msg = msg .. town:getName() .. "\n"
			end
		end
		for _, town in ipairs(EXTRA_TOWNS) do
			msg = msg .. town.name .. "\n"
		end
		player:showTextDialog(2263, msg)
		return false
	end

	if player:isPzLocked() then
		player:sendCancelMessage(T(player, "tp.pz"))
		return false		
	end

	local timeSinceLast = os.time() - player:getStorageValue(storageDelayTeleport)
	-- el Explorer se teletransporta sin espera
	if timeSinceLast < delay and not hasProfession(player, "Explorer") then
		player:sendCancelMessage(T(player, "tp.wait", delay - timeSinceLast))
		return false		
	end

	if not hasSummons(player) then
		player:sendCancelMessage(T(player, "tp.need_pokemon"))
		return false
	end

	local summon = player:getSummon()
	local summonName = summon:getName()
	local monsterType = MonsterType(summonName)
	if monsterType:canTeleport() == 0 then
		player:sendCancelMessage(T(player, "tp.cannot"))
		return false		
	end

	local extra = findExtraTown(param)
	local town = extra or Town(param)
	if town == nil then
		town = Town(tonumber(param))
	end

	if town == nil then
		player:sendCancelMessage(T(player, "tp.not_found"))
		return false
	end

	if not extra and town:getId() > availableCities then
		player:sendCancelMessage(T(player, "tp.unavailable"))
		return false
	end

	if not player:hasDiscoveredTown(town:getId()) then
		player:sendCancelMessage(T(player, "tp.undiscovered", town:getName()))
		return false
	end

	if not extra and town:getId() > 49 then
		if player:getStorageValue(quests.cathemAll.prizes[1].uid) < 2 then
			player:sendCancelMessage(T(player, "tp.catch_quest"))
			return false
		end
	end

	if player:isOnDive() then
		player:setStorageValue(storageDive, -1)
		player:removeCondition(CONDITION_OUTFIT)
	end

	if player:isDuelingWithNpc() then
		player:unsetDuelWithNpc()
	end

	player:say(summonName .. ", bring me to " .. town:getName() .. "!", TALKTYPE_SAY)
	player:teleportTo(town:getTemplePosition())
	if town:getName():lower() == "outland" then
		hondasShowTitle(player)
	end
	player:setStorageValue(storageDelayTeleport, os.time())
	return false
end
