local delay = 0.1
local bonusSpeed = 1.0 -- +100%: x2, igual que volar y montar (poke/order.lua)
local outfitMale = 1315
local outfitFemale = 1316
-- cada traje nuevo tiene su bici (tools/visual); con cualquier otro, la del Pokemon Trainer
local bikeByLook = {
	[1970] = 1315, [1971] = 1316,
	[1982] = 184, [1984] = 185, -- Explorer
	[2011] = 186, [2012] = 187, -- Urban
	[1977] = 188, [1978] = 189 -- Rescue
}
local condition = Condition(CONDITION_OUTFIT)
condition:setTicks(-1)

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if os.time() > player:getStorageValue(storageDelay) then
	       	player:setStorageValue(storageDelay, os.time() + delay)
	else
		player:sendCancelMessage(RETURNVALUE_YOUAREEXHAUSTED)
		return true
	end

	if fromPosition.x ~= 65535 then
		player:sendCancelMessage(T(player, "bike.pick_up"))
		return true
	end

	if player:getStorageValue(storageRide) == 1 then
		player:sendCancelMessage(T(player, "no.while_ride"))
		return true
	end

	if player:getStorageValue(storageFly) == 1 then
		player:sendCancelMessage(T(player, "no.while_fly"))
		return true
	end

	if player:getStorageValue(storageSurf) > 0 then
		player:sendCancelMessage(T(player, "no.while_surf"))
		return true
	end

	if player:getStorageValue(storageDive) > 0 then
		player:sendCancelMessage(T(player, "no.while_dive"))
		return true
	end

	if player:getStorageValue(storageEvent) > 0 then
		player:sendCancelMessage(T(player, "no.while_event"))
		return true
	end

	if player:getStorageValue(storageBike) > 0 then
		player:removeCondition(CONDITION_OUTFIT)
		player:changeSpeed(player:getBaseSpeed()-player:getSpeed())
		player:setStorageValue(storageBike, -1)
	elseif (gymFighting[player:getGuid()] or 0) > os.time() or player:isDuelingWithNpc() then
		player:sendCancelMessage(T(player, "gym.no_bike"))
	else
		local delta = player:getSpeed() * bonusSpeed
		if player:getSex() == PLAYERSEX_MALE then outfit = outfitMale else outfit = outfitFemale end
		-- la bici lleva los colores de la ropa: gorra o pelo, chaqueta, pantalon, y las zapatillas con el cuadro
		local look = player:getOutfit()
		outfit = bikeByLook[look.lookType] or outfit
		condition:setOutfit({lookType = outfit, lookHead = look.lookHead, lookBody = look.lookBody, lookLegs = look.lookLegs, lookFeet = look.lookFeet})
		player:addCondition(condition)
		player:setStorageValue(storageBike, 1)
		player:changeSpeed(delta)
	end

	return true
end






