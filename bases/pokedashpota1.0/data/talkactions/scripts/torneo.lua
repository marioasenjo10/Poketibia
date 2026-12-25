-- /torneo (solo GM): torneos de cartas a mano. Los que llevan rivales del servidor no dan premios.
--   /torneo abrir [segundos] [daily|weekly]   abre la inscripcion
--   /torneo rivales N   anade N rivales del servidor     /torneo empezar     /torneo cancelar     /torneo (estado)
function onSay(player, words, param)
	if not player:getGroup():getAccess() then
		return true
	end
	player:sendTextMessage(MESSAGE_INFO_DESCR, tcgTourAdmin(player, param or ""))
	return false
end
