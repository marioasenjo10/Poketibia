function onSay(player, words, param)
	player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, T(player, "cmd.serverinfo", tostring(getServerExpRate(player:getLevel())),
		configManager.getNumber(configKeys.RATE_SKILL), configManager.getNumber(configKeys.RATE_MAGIC), configManager.getNumber(configKeys.RATE_LOOT)))
	return false
end
