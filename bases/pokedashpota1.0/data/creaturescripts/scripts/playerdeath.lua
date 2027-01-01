local deathListEnabled = true
local maxDeathRecords = 5

function onDeath(player, corpse, killer, mostDamageKiller, unjustified, mostDamageUnjustified)
	local playerId = player:getId()
	if nextUseStaminaTime[playerId] ~= nil then
		nextUseStaminaTime[playerId] = nil
	end

	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "death.dead"))

	-- el entrenador despierta en el Centro Pokemon: no se deja un cuerpo tirado (va siempre vacio)
	if corpse then
		local corpseId, corpsePos = corpse:getId(), player:getPosition()
		addEvent(function()
			local tile = Tile(corpsePos)
			local body = tile and tile:getItemById(corpseId)
			if body then
				body:remove()
				corpsePos:sendMagicEffect(CONST_ME_POFF)
			end
			for _, splashId in ipairs({2016, 2019}) do -- ni manchas de sangre
				local splash = tile and tile:getItemById(splashId)
				if splash then
					splash:remove()
				end
			end
		end, 100)
	end

	-- al morir volando, montado o surfeando se baja del Pokemon: si no, al reaparecer en el templo
	-- seguia volando (con el aspecto del Pokemon) y la Pokeball se quedaba "en uso" sin Pokemon fuera
	if player:isOnFly() or player:isOnRide() or player:isOnSurf() then
		if player:isOnFly() then
			local pos = player:getPosition()
			clearFlyRing(player)
			-- el suelo de aire de debajo se quita cuando el jugador ya no esta encima
			addEvent(function()
				local tile = Tile(pos)
				local floor = tile and tile:getCreatureCount() == 0 and tile:getItemById(flyFloor)
				if floor then floor:remove() end
			end, 1000)
		end
		local ball = player:getUsingBall()
		if ball and not hasSummons(player) then
			ball:setSpecialAttribute("isBeingUsed", 0)
			pauseMoveCooldowns(ball)
		end
		player:removeCondition(CONDITION_OUTFIT)
		player:unregisterEvent("FlyEvent")
		player:setStorageValue(storageFly, -1)
		player:setStorageValue(storageRide, -1)
	end
	if player:isOnBike() then
		player:removeCondition(CONDITION_OUTFIT)
		player:setStorageValue(storageBike, -1)
	end

	if not deathListEnabled then
		return
	end

	local byPlayer = 0
	local killerName
	if killer ~= nil then
		if killer:isPlayer() then
			byPlayer = 1
		else
			local master = killer:getMaster()
			if master and master ~= killer and master:isPlayer() then
				killer = master
				byPlayer = 1
			end
		end
		killerName = killer:getName()
	else
		killerName = "field item"
	end

	local byPlayerMostDamage = 0
	local mostDamageKillerName
	if mostDamageKiller ~= nil then
		if mostDamageKiller:isPlayer() then
			byPlayerMostDamage = 1
		else
			local master = mostDamageKiller:getMaster()
			if master and master ~= mostDamageKiller and master:isPlayer() then
				mostDamageKiller = master
				byPlayerMostDamage = 1
			end
		end
		mostDamageName = mostDamageKiller:getName()
	else
		mostDamageName = "field item"
	end

	local playerGuid = player:getGuid()
	db.query("INSERT INTO `player_deaths` (`player_id`, `time`, `level`, `killed_by`, `is_player`, `mostdamage_by`, `mostdamage_is_player`, `unjustified`, `mostdamage_unjustified`) VALUES (" .. playerGuid .. ", " .. os.time() .. ", " .. player:getLevel() .. ", " .. db.escapeString(killerName) .. ", " .. byPlayer .. ", " .. db.escapeString(mostDamageName) .. ", " .. byPlayerMostDamage .. ", " .. (unjustified and 1 or 0) .. ", " .. (mostDamageUnjustified and 1 or 0) .. ")")
	local resultId = db.storeQuery("SELECT `player_id` FROM `player_deaths` WHERE `player_id` = " .. playerGuid)

	local deathRecords = 0
	local tmpResultId = resultId
	while tmpResultId ~= false do
		tmpResultId = result.next(resultId)
		deathRecords = deathRecords + 1
	end

	if resultId ~= false then
		result.free(resultId)
	end

	local limit = deathRecords - maxDeathRecords
	if limit > 0 then
		db.asyncQuery("DELETE FROM `player_deaths` WHERE `player_id` = " .. playerGuid .. " ORDER BY `time` LIMIT " .. limit)
	end

	if byPlayer == 1 then
		local targetGuild = player:getGuild()
		targetGuild = targetGuild and targetGuild:getId() or 0
		if targetGuild ~= 0 then
			local killerGuild = killer:getGuild()
			killerGuild = killerGuild and killerGuild:getId() or 0
			if killerGuild ~= 0 and targetGuild ~= killerGuild and isInWar(playerId, killer:getId()) then
				local warId = false
				resultId = db.storeQuery("SELECT `id` FROM `guild_wars` WHERE `status` = 1 AND ((`guild1` = " .. killerGuild .. " AND `guild2` = " .. targetGuild .. ") OR (`guild1` = " .. targetGuild .. " AND `guild2` = " .. killerGuild .. "))")
				if resultId ~= false then
					warId = result.getDataInt(resultId, "id")
					result.free(resultId)
				end

				if warId ~= false then
					db.asyncQuery("INSERT INTO `guildwar_kills` (`killer`, `target`, `killerguild`, `targetguild`, `time`, `warid`) VALUES (" .. db.escapeString(killerName) .. ", " .. db.escapeString(player:getName()) .. ", " .. killerGuild .. ", " .. targetGuild .. ", " .. os.time() .. ", " .. warId .. ")")
				end
			end
		end
	end

	if player:isOnDive() then
		player:setStorageValue(storageDive, -1)
	end

	if player:isOnSurf() then
		player:setStorageValue(storageSurf, -1)
	end

end
