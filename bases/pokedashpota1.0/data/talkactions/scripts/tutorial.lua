local tutorialTitles = {"POKEMON", "ORDER", "POKEDEX", "CATCH", "REVIVE", "ULTIMATE POTION", "HEAL", "Tutorial"}

function doSendNextTutorial(cid, actualId)
	local player = Player(cid)
	if not player then return false end
	if actualId > #tutorialTitles then return false end

	local window = ModalWindow {title = tutorialTitles[actualId], message = T(player, "tutorial." .. actualId)}
	window:addButton(T(player, "tutorial.next"), (
		function(button, choice)
			doSendNextTutorial(player:getId(), actualId + 1)
		end
	  )
	)

	window:setDefaultEnterButton(T(player, "tutorial.next"))
	window:addButton(T(player, "tutorial.close"))
	window:setDefaultEscapeButton(T(player, "tutorial.close"))
	window:sendToPlayer(player)

end

function doSendTutorial(cid)
	local player = Player(cid)
	if not player then return false end
	
	local window = ModalWindow { title = "Tutorial", message = T(player, "tutorial.welcome") }
	window:addButton(T(player, "tutorial.next"), (
		function(button, choice)
			doSendNextTutorial(player:getId(), 1)
		end
	  )
	)
	window:setDefaultEnterButton(T(player, "tutorial.next"))
	window:addButton(T(player, "tutorial.close"))
	window:setDefaultEscapeButton(T(player, "tutorial.close"))
	window:sendToPlayer(player)

end
 
function onSay(player, words, param)
    local points = player:getLevel()
    doSendTutorial(player:getId())
    return false
end
