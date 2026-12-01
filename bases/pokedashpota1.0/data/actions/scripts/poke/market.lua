-- Maquina del mercado (34295) y taquilla de al lado (34296), en las tiendas (lib/core/pokemarket.lua).
-- Devolver true hace que el motor no abra la taquilla como un contenedor.
local LOCKER_ID = 34296

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
	-- solo la que esta en el suelo: una guardada en la mochila no abre el mercado
	if fromPosition.x == 65535 then
		return false
	end
	player:openPokeMarket(item:getPosition(), item:getId() == LOCKER_ID)
	return true
end
