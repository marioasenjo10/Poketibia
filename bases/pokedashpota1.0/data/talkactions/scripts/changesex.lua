local premiumDaysCost = 3

function onSay(player, words, param)
	if player:getGroup():getAccess() then
		player:setSex(player:getSex() == PLAYERSEX_FEMALE and PLAYERSEX_MALE or PLAYERSEX_FEMALE)
		player:sendTextMessage(MESSAGE_INFO_DESCR, T(player, "cmd.sex_changed"))
		return false
	end

	if player:getPremiumDays() >= premiumDaysCost then
		player:removePremiumDays(premiumDaysCost)
		player:setSex(player:getSex() == PLAYERSEX_FEMALE and PLAYERSEX_MALE or PLAYERSEX_FEMALE)
		player:sendTextMessage(MESSAGE_INFO_DESCR, T(player, "cmd.sex_changed_days", premiumDaysCost))
	else
		player:sendCancelMessage(T(player, "cmd.sex_no_days", premiumDaysCost))
		player:getPosition():sendMagicEffect(CONST_ME_POFF)
	end
	return false
end
