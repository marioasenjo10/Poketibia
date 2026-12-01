-- Portales de las guaridas (lib/core/guaridas.lua): el de cada especie y el de salida de las salas.
function onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end

	if item.actionid == guaridaSettings.exitActionId then
		guaridaLeave(player, T(player, "den.left_den"))
		return true
	end

	for _, guarida in ipairs(guaridaList) do
		if item.actionid == guarida.entryActionId then
			local back = Position(fromPosition.x, fromPosition.y, fromPosition.z)
			if not guaridaEnter(player, guarida, back) then
				-- se le aparta del portal para que pueda volver a pisarlo
				player:teleportTo(back, true)
			end
			break
		end
	end
	return true
end
