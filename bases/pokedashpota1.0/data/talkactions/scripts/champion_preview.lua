-- GM: "/campeon" ensena la escena del campeon y la eleccion de profesion sin ganar la Liga, para probarlas.
function onSay(player, words, param)
	if not player:getGroup():getAccess() then
		return true
	end
	professionOnLeagueWin(player, true)
	return false
end
