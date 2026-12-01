local shutdownAtServerSave = false
local cleanMapAtServerSave = false

local function serverSave()
	if shutdownAtServerSave then
		Game.setGameState(GAME_STATE_SHUTDOWN)
	else
--		Game.setGameState(GAME_STATE_CLOSED)

		if cleanMapAtServerSave then
			cleanMap()
		end

--		Game.setGameState(GAME_STATE_NORMAL)
		saveServer()
	end
end

local function secondServerSaveWarning()
	i18nBroadcast("server.saving_one")
	addEvent(serverSave, 60000)
end

local function firstServerSaveWarning()
	i18nBroadcast("server.saving", 3)
	addEvent(secondServerSaveWarning, 120000)
end

function onThink(interval)
	i18nBroadcast("server.saving", 5)
--	Game.setGameState(GAME_STATE_STARTUP)
	addEvent(firstServerSaveWarning, 120000)
	return not shutdownAtServerSave
end
