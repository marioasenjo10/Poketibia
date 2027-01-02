-- cadena de la boya en el fondo del mar: sube a la superficie (lib/core/atlan.lua)
function onStepIn(creature, item, position, fromPosition)
	if creature:isPlayer() and fromPosition.z == position.z then
		atlanUp(creature, position)
	end
	return true
end
