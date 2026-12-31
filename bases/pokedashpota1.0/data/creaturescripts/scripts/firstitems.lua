local firstItems = {8922}
local name = "Pikachu"
--local portraitId = 27141

-- trajes nuevos (tools/visual): gorra o pelo, chaqueta, pantalon, y zapatillas con la bici. Estos son sus colores de
-- serie; se ponen una sola vez por personaje y despues manda lo que elija en la ventana de trajes
local storageTrainerLook = 5022 -- 1: Pokemon Trainer hecho; 2: tambien los demas trajes nuevos
local lookColors = {
	[1970] = {50, 87, 50, 94},
	[1971] = {77, 66, 50, 78},
	[1982] = {94, 46, 20, 58},
	[1984] = {77, 46, 20, 58},
	[2011] = {76, 0, 76, 77},
	[2012] = {77, 0, 76, 77},
	[1977] = {78, 50, 57, 94},
	[1978] = {77, 50, 57, 94}
}
-- trajes antiguos retirados (enabled="no" en XML/outfits.xml) y el nuevo que recibe quien los llevaba
local retiredLooks = {
	[1979] = 1982, [1980] = 1984, -- Bug Catcher
	[2005] = 2011, [2006] = 2012, -- Super Nerd
	[1974] = 2011, [1973] = 2012 -- Gentleman y Beauty
}

local function updateTrainerLook(player)
	local done = player:getStorageValue(storageTrainerLook)
	if done >= 2 then
		return
	end
	player:setStorageValue(storageTrainerLook, 2)
	local outfit = player:getOutfit()
	if done == 1 and (outfit.lookType == 1970 or outfit.lookType == 1971) then
		return
	end
	outfit.lookType = retiredLooks[outfit.lookType] or outfit.lookType
	local colors = lookColors[outfit.lookType]
	if colors then
		outfit.lookHead, outfit.lookBody, outfit.lookLegs, outfit.lookFeet = colors[1], colors[2], colors[3], colors[4]
		player:setOutfit(outfit)
	end
end

function onLogin(player)
	-- ventanas del Profesor Oak (eleccion de inicial)
	player:registerEvent("ProgressionModal")
	updateTrainerLook(player)
	if player:getLastLoginSaved() == 0 and progressionNewStartEnabled then
		-- inicio nuevo: Pueblo Paleta, sin Pokemon; Oak le da el inicial (data/lib/core/progression.lua)
		for i = 1, #firstItems do
			player:addItem(firstItems[i], 1)
		end
		player:addSlotItems()
		if not player:getSlotItem(CONST_SLOT_BACKPACK) then
			player:addItem(1988, 1, false, CONST_SLOT_BACKPACK)
		end
		player:checkPokemonBelt()
		progressionSetupNewPlayer(player)
	elseif player:getLastLoginSaved() == 0 then
		for i = 1, #firstItems do
			player:addItem(firstItems[i], 1)
		end
		-- Check slots	
		player:addSlotItems()
--		player:addItem(player:getSex() == 0 and 2651 or 2650, 1)
--		player:addItem(1987, 1):addItem(2674, 1)
		local monsterType = MonsterType(name)
		local baseHealth = monsterType:getMaxHealth()
		local maxHealth = math.floor(baseHealth * statusGainFormula(player:getLevel(), 0, 0, 0) * getPokemonShinyStatMultiplier(name))
		if not player:getSlotItem(CONST_SLOT_BACKPACK) then
			player:addItem(1988, 1, false, CONST_SLOT_BACKPACK)
		end
		local backpack = player:getSlotItem(CONST_SLOT_BACKPACK)
		-- el pokemon inicial va al cinturon pokemon
		player:checkPokemonBelt()
		local addPokeball = (player:getPokemonBelt() or backpack):addItem(26661, 1)
--		player:addItem(27141, 1, false, 1, CONST_SLOT_HEAD)
		if addPokeball then
			addPokeball:setSpecialAttribute("pokeName", name)
			addPokeball:setSpecialAttribute("pokeBoost", 0)
			addPokeball:setSpecialAttribute("pokeMaxHealth", maxHealth)
			addPokeball:setSpecialAttribute("pokeHealth", maxHealth)
			addPokeball:setSpecialAttribute("pokeLove", 0)
		else
			print("WARNING! Player " .. player:getName() .. " without initial pokeball.")
		end
		player:addItem(26662, 100)
		player:addItem(27642, 20)
	end
	-- mochila PKA permanente
	if not player:getSlotItem(CONST_SLOT_BACKPACK) then
		player:addItem(1988, 1, false, CONST_SLOT_BACKPACK)
	end
	-- todos tienen la bici desde el principio, fija en su casilla (lib/core/bike.lua)
	player:ensureBike()
	-- archivador de cartas, fijo en la casilla CARTAS (lib/core/tcgcards.lua)
	player:ensureTcgBinder()
	guaridaOnLogin(player)
	retoOnLogin(player)
	player:checkLevelMilestones()
	-- panel de tareas: al entrar y otra vez al segundo (por si el cliente aun no estaba listo)
	if player:isOnProgression() then
		progressionRepairChain(player)
		progressionContinueStory(player)
		player:sendTasks()
		addEvent(function(playerId)
			local p = Player(playerId)
			if p then
				p:sendTasks()
				if progressionNeedsStarter(p) and p:getLastLoginSaved() > 0 then
					p:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(p, "login.no_pokemon"))
				end
			end
		end, 1500, player:getId())
	end
	return true
end
