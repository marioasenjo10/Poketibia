local legendaryIndex = {144, 145, 146, 150, 151, 243, 244, 245, 249, 250, 251, 377, 378, 379, 380, 381, 382, 383, 384, 385, 386}

function onSay(player, words, param)
	local catchRemainTable = {}
	for i = 1, 386 do
		if not isInArray(legendaryIndex, i) then 
			table.insert(catchRemainTable, i)
		end
	end
	local catchRemain = player:getCatchRemain(catchRemainTable)
	if catchRemain == 0 then
		player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, T(player, "cmd.catch_all"))
	else
		player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, T(player, "cmd.catch_left", catchRemain) )
	end

	return false
end
