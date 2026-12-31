-- Cuentas de prueba: pueden usar /town, /hora y /progreso sin ser GM.
-- Solo desde el propio ordenador o su red: con el servidor abierto a internet, quien entre desde fuera
-- con una de estas cuentas es un jugador normal.
local TEST_ACCOUNTS = {claudetest1 = true}

function isLocalAddress(ip)
	local a, b = tostring(ip):match("^(%d+)%.(%d+)%.")
	a, b = tonumber(a), tonumber(b)
	return a == 127 or a == 10 or (a == 192 and b == 168) or (a == 172 and b ~= nil and b >= 16 and b <= 31)
end

function isTestAccount(player)
	if not isLocalAddress(Game.convertIpToString(player:getIp())) then
		return false
	end
	local resultId = db.storeQuery("SELECT `name` FROM `accounts` WHERE `id` = " .. player:getAccountId())
	if not resultId then
		return false
	end
	local name = result.getDataString(resultId, "name")
	result.free(resultId)
	return TEST_ACCOUNTS[name:lower()] == true
end
