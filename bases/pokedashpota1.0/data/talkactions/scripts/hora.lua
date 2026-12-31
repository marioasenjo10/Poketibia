-- /hora: dice la hora del juego. /hora 23:30 la fija para probar la luz (sin parar el reloj). /hora no: vuelve a la normal.
-- Para GM y para las cuentas de prueba (servidor local).
-- isTestAccount: data/lib/core/testaccounts.lua

function onSay(player, words, param)
	if not player:getGroup():getAccess() and not isTestAccount(player) then
		return true
	end
	local hour, minute = param:match("(%d+):?(%d*)")
	if hour then
		forceDayLight((tonumber(hour) * 60 + (tonumber(minute) or 0)) % 1440)
	elseif param ~= "" then
		forceDayLight(nil)
	end
	local now = getWorldTime()
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("Hora del juego: %d:%02d%s", math.floor(now / 60), now % 60,
		dayLightForced and string.format(". Luz fijada a las %d:%02d", math.floor(dayLightForced / 60), dayLightForced % 60) or ""))
	return false
end
