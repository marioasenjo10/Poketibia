-- Casillas de delante de los cofres que guardaba un legendario. Ya no hay legendarios sueltos (estan en los
-- retos de grupo), asi que nadie podria pasar: quedan abiertas, menos dos salas.
--   la de los cristales: trofeo para quien haya ganado el reto de Mewtwo
--   la de Mew: no se llega a pie; sigue como estaba
function onStepIn(creature, item, position, fromPosition)
	if not creature:isPlayer() then
		return false
	end

	local message
	if position.z == 10 and position.x == 1182 then
		message = not retoHasWon(creature, "mewtwo") and "tile.mewtwo"
	elseif position.z == 1 then
		message = not creature:hasKilledLegendaryPokemon() and "tile.legendary"
	end
	if message then
		creature:sendTextMessage(MESSAGE_INFO_DESCR, T(creature, message))
		creature:teleportTo(fromPosition, true)
		return false
	end

	return true
end
