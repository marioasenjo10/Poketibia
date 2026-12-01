-- "pkdrune <casilla>": habilidad de profesion de la barra de abajo (lib/core/profrunes.lua)
function onSay(player, words, param)
	useProfessionAbility(player, param)
	return false
end
