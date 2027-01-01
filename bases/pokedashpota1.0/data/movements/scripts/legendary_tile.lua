-- Casillas de delante de los cofres que guardaba un legendario. Ya no hay legendarios sueltos (estan en los
-- retos de grupo), asi que nadie podria pasar: quedan abiertas, menos las dos salas cuyo cofre da un legendario.
local function guardsLegendaryPrize(position)
	return position.z == 1 or (position.z == 10 and position.x == 1182) -- Mew y la sala de los cristales (Mewtwo)
end

function onStepIn(creature, item, position, fromPosition)
	if not creature:isPlayer() then
		return false
	end

	if guardsLegendaryPrize(position) and not creature:hasKilledLegendaryPokemon() then
		creature:sendTextMessage(MESSAGE_INFO_DESCR, T(creature, "tile.legendary"))
		creature:teleportTo(fromPosition, true)
		return false
	end

	return true
end
