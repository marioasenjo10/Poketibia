function onLogin(player)
	local loginStr = T(player, "login.welcome", configManager.getString(configKeys.SERVER_NAME))
	if player:getLastLoginSaved() <= 0 then
		-- con el inicio nuevo, el aspecto se elige al acabar la intro del Profesor Oak (progression.lua)
		if not progressionNewStartEnabled then
			loginStr = loginStr .. T(player, "login.outfit")
			player:sendOutfitWindow()
		end
		player:enableAutoLoot()
	else
		if loginStr ~= "" then
			player:sendTextMessage(MESSAGE_STATUS_DEFAULT, loginStr)
		end

		loginStr = T(player, "login.last", os.date("%d/%m/%Y %H:%M", player:getLastLoginSaved()))
	end
	player:sendTextMessage(MESSAGE_STATUS_DEFAULT, loginStr)

	-- Stamina
	nextUseStaminaTime[player.uid] = 0

	-- Promotion
	local vocation = player:getVocation()
	local promotion = vocation:getPromotion()
	if player:isPremium() then
		local value = player:getStorageValue(STORAGEVALUE_PROMOTION)
		if not promotion and value ~= 1 then
			player:setStorageValue(STORAGEVALUE_PROMOTION, 1)
		elseif value == 1 then
			player:setVocation(promotion)
		end
	elseif not promotion then
		player:setVocation(vocation:getDemotion())
	end

	-- Events
	player:registerEvent("PlayerDeath")
	player:registerEvent("ExtendedOpcode")
	player:registerEvent("DropLoot")
	player:registerEvent("MonsterHealthChange")
	player:registerEvent("TrainerAdvance")
	-- iconos de pokemon en las pokeballs: reenviar todo al entrar
	player:registerEvent("PokeballIcons")
	if pokeballIconsSent then
		pokeballIconsSent[player:getId()] = nil
	end
	if itemCountsSent then
		itemCountsSent[player:getId()] = nil
	end

	-- Update questlog
	player:updateQuestLog()

	-- Refresh Pokemon Bar
	player:refreshPokemonBar({}, {})

	-- Dinero solo en el banco: monedas antiguas al banco y saldo al cliente
	player:convertCoinsToBank()
	player:sendBankBalance()

	-- el peso no importa: capacidad practicamente infinita
	if player.setCapacity then
		player:setCapacity(100000000)
	end

	-- Nombres de las ciudades para el mapa grande del cliente
	player:checkTownDiscovery()
	player:sendTownList()
	-- Centros Pokemon y tiendas en el mapa
	player:sendMapPois()
	-- siguiente gimnasio en el mapa (lib/core/progression.lua)
	player:sendNextGym()

	-- Check fly
--	if player:getStorageValue(storageFly) > 0 or player:getStorageValue(storageSurf) > 0 or player:getStorageValue(storageDive) > 0 then
--		player:setStorageValue(storageFly, -1)
--		player:setStorageValue(storageSurf, -1)
--		player:setStorageValue(storageDive, -1)
--		print("check 14")
--		player:teleportTo(player:getTown():getTemplePosition())
--		print("check 15")
--	end

	
	if player:isOnSurf() then -- Check surf
		local totalSpeed = player:getStorageValue(storageLogoutSpeed) or 50
		if totalSpeed < 50 then totalSpeed = 50 end
		player:changeSpeed(-player:getSpeed() + totalSpeed)
	elseif player:isOnRide() then -- Check ride
		local summonName = player:getSummonNameFromBall()
		local monsterType = MonsterType(summonName)
		if monsterType and monsterType:isRideable() > 0 then
			local totalSpeed = player:getStorageValue(storageLogoutSpeed) or 50
			if totalSpeed < 50 then totalSpeed = 50 end
			player:changeSpeed(-player:getSpeed() + totalSpeed)
			doChangeOutfit(player:getId(), player:getRideOutfit(monsterType:isRideable() > 1 and monsterType:isRideable() or monsterType:getOutfit().lookType))
		else
			print("WARNING! Player " .. player:getName() .. " summonName not found onLogin for ride!")
			player:setStorageValue(storageRide, -1)
			player:teleportTo(player:getTown():getTemplePosition())
		end		
	elseif player:isOnFly() then -- Check fly
		local summonName = player:getSummonNameFromBall()
		local monsterType = MonsterType(summonName)
		if monsterType and monsterType:isFlyable() > 0 then
			local totalSpeed = player:getStorageValue(storageLogoutSpeed) or 50
			if totalSpeed < 50 then totalSpeed = 50 end
			player:changeSpeed(-player:getSpeed() + totalSpeed)
			doChangeOutfit(player:getId(), player:getRideOutfit(monsterType:isFlyable() > 1 and monsterType:isFlyable() or monsterType:getOutfit().lookType))
			player:activateFly()
		else
			print("WARNING! Player " .. player:getName() .. " summonName not found onLogin for fly!")
			player:setStorageValue(storageFly, -1)
			player:teleportTo(player:getTown():getTemplePosition())
		end
	elseif player:isOnDive() then -- Check dive
		doChangeOutfit(player:getId(), {lookType = 267})
	end

	-- Check evo
	if player:getStorageValue(storageEvolving) == 1 then
		player:setStorageValue(storageEvolving, -1)
		print("WARNING! Player " .. player:getName() .. " got problems while evolving summon.")
	end

	-- Check events
	if player:isOnEvent() then
		player:setStorageValue(storageEvent, -1)
		print("WARNING! Player " .. player:getName() .. " left event.")
	end

	-- Check duel
	if player:isDuelingWithNpc() then
		player:unsetDuelWithNpc()
	end

	-- Check league
	if player:isOnLeague() then
		player:setOutLeague()
		player:teleportTo(player:getTown():getTemplePosition())
		print("WARNING! Player " .. player:getName() .. " left league.")
	end

	-- Check slots
	player:addSlotItems()
	-- Cinturon pokemon (la primera vez se llena con las pokeballs de la mochila)
	player:checkPokemonBelt()

	-- No pokes are being used
--	local balls = player:getPokeballs()
--	for i = 1, #balls do
--		local ball = balls[i]
--		ball:setSpecialAttribute("isBeingUsed", 0)
--	end

	-- Check if there are pokes in ammo slot and portrait
	local item = player:getSlotItem(CONST_SLOT_AMMO)
	if item then
		local depot = player:getInbox()
		addBall = item:moveTo(depot)
		if not addBall then
			print("WARNING! Player " .. player:getName() .. " had problems sending ball from ammo to cp.")
		else
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "login.to_pc"))
		end
	end
	local portrait = player:getSlotItem(CONST_SLOT_HEAD)
	-- el archivador de cartas vive en esta casilla: ese no se quita (lib/core/tcgcards.lua)
	if portrait and portrait:getId() ~= TCG_BINDER_ITEM then
		removePortrait = player:removeItem(portrait:getId(), 1)
		if not removePortrait then
			print("WARNING! Player " .. player:getName() .. " had problems removing portrait from head.")
		end
	end
	-- quien ya tiene inicial pero no archivador, lo recibe al entrar
	player:ensureTcgBinder()
	-- lo que tuviera pendiente de una apuesta de cartas (lib/core/tcgbets.lua)
	tcgBetOnLogin(player)
	-- cartas de lo ya capturado, sobres pendientes y reparto semanal (lib/core/tcgpacks.lua)
	tcgPacksOnLogin(player)
	-- premio por entrar cada dia (lib/core/dailyreward.lua)
	dailyOnLogin(player)
	-- premios de torneo pendientes (lib/core/tcgtournament.lua)
	tcgTourDeliver(player)

	if not monstersTable then
		buildDex()
	end

	-- Check bug quest Oak
--	if player:getStorageValue(quests.cathemAll.prizes[1].uid) == 2 then
--		local catchRemainTable = {}
--		for i = 1, 386 do
--			if not isInArray(legendaryIndex, i) then 
--				table.insert(catchRemainTable, i)
--			end
--		end
--		if player:getCatchRemainNumber(catchRemainTable) > 0 then
--			print("WARNING! Player " .. player:getName() .. " bugou quest Professor Oak!!")
--		end
--	end

	-- Announces
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "login.welcome", "Pokedash Pota v1.0"))

	-- mochila PKA permanente: no se pierde al morir y siempre existe
--	if not player:getSlotItem(CONST_SLOT_BACKPACK) then
--		player:addItem(1988, 1, false, CONST_SLOT_BACKPACK)
--	end

	-- campeon de la Liga sin profesion: se la ofrece (lib/core/professions.lua)
	professionOnLogin(player)
	-- luz de la hora que es (lib/core/luzdia.lua)
	player:sendDayLight()

	return true
end
