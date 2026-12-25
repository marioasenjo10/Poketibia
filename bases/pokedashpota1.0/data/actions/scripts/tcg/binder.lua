-- Archivador de cartas (objeto clave): al usarlo se abre el album de cartas (data/lib/core/tcgcards.lua)
function onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if not TCG_ENABLED then
		return false
	end
	tcgOpenAlbum(player)
	return true
end
