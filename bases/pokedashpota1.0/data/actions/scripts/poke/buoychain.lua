-- lo mismo que pisarla (movements/scripts/buoychain.lua), con un clic
function onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return atlanUp(player, item:getPosition())
end
