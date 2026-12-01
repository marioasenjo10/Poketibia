function onSay(player, words, param)
	local housePrice = configManager.getNumber(configKeys.HOUSE_PRICE)
	if housePrice == -1 then
		return true
	end

	if not player:isPremium() then
		player:sendCancelMessage(T(player, "cmd.need_premium"))
		return false
	end

	local position = player:getPosition()
	position:getNextPosition(player:getDirection())

	local tile = Tile(position)
	local house = tile and tile:getHouse()
	if house == nil then
		player:sendCancelMessage(T(player, "cmd.house_look_door"))
		return false
	end

	if house:getOwnerGuid() > 0 then
		player:sendCancelMessage(T(player, "cmd.house_owned"))
		return false
	end

	if player:getHouse() then
		player:sendCancelMessage(T(player, "cmd.house_already"))
		return false
	end

	local price = house:getTileCount() * housePrice
	if not player:removeMoney(price) then
		player:sendCancelMessage(T(player, "npc.no_money"))
		return false
	end

	house:setOwnerGuid(player:getGuid())
	player:sendTextMessage(MESSAGE_INFO_DESCR, T(player, "cmd.house_bought"))
	return false
end
