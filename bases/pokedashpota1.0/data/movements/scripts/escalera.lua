-- Escaleras de mano (1386 y 3678): su dibujo es ahora una escalera normal, asi que tambien se suben andando, no solo con clic.
function onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	-- quien llega desde otro piso (bajando por el hueco) no vuelve a subir
	if not player or fromPosition.z ~= position.z then
		return true
	end

	local target = Position(position.x, position.y, position.z)
	target:moveUpstairs()
	local tile = Tile(target)
	if target.z == position.z or not tile or not tile:getGround() then
		return true
	end
	if player:isPzLocked() and tile:hasFlag(TILESTATE_PROTECTIONZONE) then
		player:sendTextMessage(MESSAGE_STATUS_SMALL, Game.getReturnMessage(RETURNVALUE_PLAYERISPZLOCKED))
		return true
	end
	player:teleportTo(target, false)
	return true
end
