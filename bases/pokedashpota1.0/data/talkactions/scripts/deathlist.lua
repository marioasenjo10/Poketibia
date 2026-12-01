function onSay(player, words, param)
	local resultId = db.storeQuery("SELECT `id`, `name` FROM `players` WHERE `name` = " .. db.escapeString(param))
	if resultId ~= false then
		local targetGUID = result.getDataInt(resultId, "id")
		local targetName = result.getDataString(resultId, "name")
		result.free(resultId)
		local str = ""
		local breakline = ""

		local resultId = db.storeQuery("SELECT `time`, `level`, `killed_by`, `is_player` FROM `player_deaths` WHERE `player_id` = " .. targetGUID .. " ORDER BY `time` DESC")
		if resultId ~= false then
			repeat
				if str ~= "" then
					breakline = "\n"
				end
				local killed_by = result.getDataString(resultId, "killed_by")
				local when = os.date("%d/%m/%Y %H:%M:%S", result.getDataInt(resultId, "time"))
				str = str .. breakline .. " " .. T(player, "cmd.death_line", when, result.getDataInt(resultId, "level"), killed_by)
			until not result.next(resultId)
			result.free(resultId)
		end

		if str == "" then
			str = T(player, "cmd.no_deaths")
		end
		player:popupFYI(T(player, "cmd.deathlist", targetName, str))
	else
		player:sendCancelMessage(T(player, "cmd.no_player"))
	end
	return false
end
