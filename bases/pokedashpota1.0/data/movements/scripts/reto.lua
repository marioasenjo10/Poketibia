-- Runas de los altares y salida de los retos de grupo (lib/core/retos.lua)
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
			retoAsk(player, reto)
			break
		end
	end
	return true
end
