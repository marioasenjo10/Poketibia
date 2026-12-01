-- Objeto usado sobre una fila de la Pokebar ("pkdbar 2 3175"). La logica: lib/core/pokebaruse.lua. No sale en el chat.
function onSay(player, words, param)
	onPokebarUseRequest(player, param)
	return false
end
