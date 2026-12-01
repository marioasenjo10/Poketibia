function onUse(player, item, fromPosition, target, toPosition, isHotkey)
	player:sendTextMessage(MESSAGE_INFO_DESCR, T(player, "misc.time", getFormattedWorldTime()))
	return true
end
