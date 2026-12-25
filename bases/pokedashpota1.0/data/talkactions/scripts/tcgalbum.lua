-- Comando oculto que manda el cliente (modules/game_tcgcards): "tcgalbum abrir"
function onSay(player, words, param)
	if TCG_ENABLED then
		tcgAlbumCommand(player, param or "")
	end
	return false
end
