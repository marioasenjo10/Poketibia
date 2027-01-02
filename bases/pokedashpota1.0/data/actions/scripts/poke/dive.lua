-- boya roja: baja al fondo del mar. Se sube por la cadena (lib/core/atlan.lua) o con !up
function onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local position = item:getPosition()
	local newPosition = Position(position.x, position.y, position.z + 1)
	local tile = Tile(newPosition)

	if not tile then
		player:sendCancelMessage(RETURNVALUE_NOTPOSSIBLE)
		return true
	end

	if tile:hasFlag(TILESTATE_PROTECTIONZONE) and player:isPzLocked() then
		player:sendTextMessage(MESSAGE_STATUS_SMALL, Game.getReturnMessage(RETURNVALUE_PLAYERISPZLOCKED))
		return true
	end

	player:setStorageValue(storageDive, 1)
	player:teleportTo(newPosition, false)
	atlanOnDive(player, true)
	return true
end
