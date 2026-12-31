-- Portales de los retos de grupo (lib/core/retos.lua)
function onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end
	if item.actionid == retoSettings.exitActionId then
		retoLeave(player)
		return true
	end
	for _, reto in ipairs(retoList) do
		if item.actionid == reto.entryActionId then
			local back = Position(fromPosition.x, fromPosition.y, fromPosition.z)
			if not retoEnter(player, reto, back) then
				player:teleportTo(back, true)
			end
			break
		end
	end
	return true
end
