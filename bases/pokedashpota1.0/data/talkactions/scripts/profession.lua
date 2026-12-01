-- "!profesion" (ver la tuya o volver a abrir la eleccion) y "pkdprof choose <Profesion>" (la escena del cliente)
function onSay(player, words, param)
	professionCommand(player, words == "pkdprof" and param or "")
	return false
end
