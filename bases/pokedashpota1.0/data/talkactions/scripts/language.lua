-- Idioma del jugador (lib/core/i18n.lua). "pkdlang es" lo manda el cliente solo; "!idioma pt" lo escribe
-- el jugador. No salen en el chat.
function onSay(player, words, param)
	local code = (param or ""):lower():match("^%s*(%a%a)%s*$")
	if not code or not LANGUAGES[code] then
		if words ~= "pkdlang" then
			player:sendTextMessage(MESSAGE_INFO_DESCR, T(player, "language.usage"))
		end
		return false
	end
	player:setLanguage(code)
	if words ~= "pkdlang" then
		player:sendTextMessage(MESSAGE_INFO_DESCR, T(player, "language.changed"))
	end
	return false
end
