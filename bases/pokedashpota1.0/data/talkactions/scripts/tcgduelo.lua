-- Comando oculto que manda el cliente (modules/game_tcgduel). Ordenes: ver data/lib/core/tcgduelnet.lua
function onSay(player, words, param)
	if TCG_ENABLED then
		tcgDuelCommand(player, param or "")
	end
	return false
end
