-- /town <ciudad>: te lleva al centro de la ciudad (por ejemplo /town pewter).
-- Tambien lo pueden usar las cuentas de prueba de TEST_ACCOUNTS (servidor local), aunque no sean GM.
-- isTestAccount: data/lib/core/testaccounts.lua

function onSay(player, words, param)
	if not player:getGroup():getAccess() and not isTestAccount(player) then
		return true
	end

	local town = Town(param)
	if town == nil then
		town = Town(tonumber(param))
	end

	if town == nil then
		player:sendCancelMessage("Town not found.")
		return false
	end

	player:teleportTo(town:getTemplePosition())
	return false
end
