-- /cartas (solo GM) para probar las cartas TCG
--   /cartas dar N [jugador]   mete la carta N en el archivador
--   /cartas sobre [jugador]   da un sobre sin abrir
--   /cartas archivador [jugador]  le da el archivador
--   /cartas todo [jugador]    llena el album con una copia de cada carta
--   /cartas reset [jugador]   vacia el album
--   /cartas estado [jugador]  cuantas cartas tiene
function onSay(player, words, param)
	if not player:getGroup():getAccess() then
		return true
	end
	if not TCG_ENABLED then
		player:sendCancelMessage("Faltan los datos de las cartas: tools/tcgdex/descargar-cartas.bat")
		return false
	end
	local cmd, rest = (param or ""):match("^(%S*)%s*(.*)$")
	local number, targetName
	if cmd == "dar" then
		number, targetName = rest:match("^(%d+)%s*(.*)$")
		number = tonumber(number)
	else
		targetName = rest
	end
	local target = player
	if targetName and targetName ~= "" then
		target = Player(targetName)
		if not target then
			player:sendCancelMessage("Ese jugador no esta conectado.")
			return false
		end
	end

	if cmd == "dar" then
		if not number or not tcgCards[number] then
			player:sendCancelMessage("Carta no valida (1-" .. tcgCardSet.total .. ").")
		else
			tcgAddCard(target, number)
			player:sendTextMessage(MESSAGE_INFO_DESCR, "Dada " .. tcgCardLabel(number) .. " a " .. target:getName() .. ".")
		end
	elseif cmd == "archivador" then
		target:ensureTcgBinder()
	elseif cmd == "sobre" then
		tcgGivePacks(target, 1, "packs.gift")
	elseif cmd == "todo" then
		for n in pairs(tcgCards) do
			if target:getTcgCount(n) <= 0 then
				target:setStorageValue(TCG_ALBUM_STORAGE + n, 1)
			end
		end
		target:sendTcgAlbum()
		player:sendTextMessage(MESSAGE_INFO_DESCR, "Album completo para " .. target:getName() .. ".")
	elseif cmd == "reset" then
		for n in pairs(tcgCards) do
			target:setStorageValue(TCG_ALBUM_STORAGE + n, -1)
			target:setStorageValue(TCG_BOUND_STORAGE + n, -1)
		end
		target:sendTcgAlbum()
		player:sendTextMessage(MESSAGE_INFO_DESCR, "Album vaciado para " .. target:getName() .. ".")
	else
		player:sendTextMessage(MESSAGE_INFO_DESCR, string.format("%s tiene %d/%d cartas. Uso: /cartas dar N | sobre | archivador | todo | reset | estado [jugador]",
			target:getName(), target:getTcgCollected(), tcgCardSet.total))
	end
	return false
end
