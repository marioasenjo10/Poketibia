function onUse(player, item, fromPosition, target, toPosition, isHotkey)

	local msg = T(player, "misc.coins", player:getBankBalance(), player:getTokens())
	player:showTextDialog(item:getId(), msg)

	return true
end
