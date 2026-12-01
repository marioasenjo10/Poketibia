function onSay(player, words, param)
	if player:isAutoLooting() then
		player:disableAutoLoot()
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "cmd.autoloot_off"))
	else
		player:enableAutoLoot()
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "cmd.autoloot_on"))
	end
	return false
end
