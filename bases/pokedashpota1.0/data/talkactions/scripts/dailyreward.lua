-- Comando oculto que manda el cliente (modules/game_dailyreward): abre el calendario. Ver data/lib/core/dailyreward.lua
function onSay(player, words, param)
	dailyCommand(player)
	return false
end
