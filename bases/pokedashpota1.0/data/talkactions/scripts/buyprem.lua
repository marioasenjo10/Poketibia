local config = {
	days = 30,
	maxDays = 45,
	price = 200000
}

function onSay(player, words, param)
	if configManager.getBoolean(configKeys.FREE_PREMIUM) then
		return true
	end

	if player:getPremiumDays() + config.days <= config.maxDays then
		if player:removeMoney(config.price) then
			player:addPremiumDays(config.days)
			player:sendTextMessage(MESSAGE_INFO_DESCR, T(player, "cmd.premium_bought", config.days))
		else
			player:sendCancelMessage(T(player, "cmd.premium_money", config.days, config.price))
			player:getPosition():sendMagicEffect(CONST_ME_POFF)
		end
	else
		player:sendCancelMessage(T(player, "cmd.premium_max", config.maxDays))
		player:getPosition():sendMagicEffect(CONST_ME_POFF)
	end
	return false
end
