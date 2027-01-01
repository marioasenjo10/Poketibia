-- La grieta de la Calle Victoria (lib/core/hondas.lua)
function onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if player and not hondasEnter(player) then
		-- se le aparta para que pueda volver a pisarla
		player:teleportTo(Position(fromPosition.x, fromPosition.y, fromPosition.z), true)
	end
	return true
end
