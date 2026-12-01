-- Botin del cliente (modules/game_loot): "pkdloot open 1", "pkdloot take 27670 100 1"...
-- La logica esta en lib/core/lootbag.lua. No sale en el chat.
function onSay(player, words, param)
	onLootBagRequest(player, param)
	return false
end
