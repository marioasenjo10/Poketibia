-- Profesiones: se eligen al ganar la Liga (antes las vendia el NPC Job Manager).
--
-- * Al ganar la Liga por primera vez sale la escena del campeon con el equipo (cliente: modules/game_intro,
--   opcode 91) y, si no se tiene profesion, la de elegirla. Quien ya era campeon sin profesion la ve al entrar.
-- * Cambiarla cuesta un Certificado de profesion (PROFESSION_ITEM; la tienda de diamantes esta por hacer).
-- * El cliente contesta con la orden oculta "pkdprof choose <Profesion>". "!profesion" explica la que se tiene
--   y vuelve a abrir la eleccion si esta pendiente.
-- * Efectos: Hunter y Knight en newfunctions.lua y creaturescripts/scripts/monsterhealthchange.lua; Catcher en
--   catch.lua y en la aparicion de shiny; las runas en profrunes.lua; Druid en potion.lua, healrune.lua y los ataques de curar; Explorer en
--   events/scripts/player.lua (experiencia), corpseloot.lua (botin) y guaridas.lua (entrada gratis).

PROFESSIONS = {"Hunter", "Knight", "Catcher", "Druid", "Explorer"}
PROFESSION_ITEM = 6499 -- profession certificate

hunterDamageBuff = 1.1               -- ataque de tus Pokemon, golpes basicos incluidos
knightHealthBuff = 1.12             -- vida de tus Pokemon
knightMonsterDamageFactor = 0.9     -- dano que reciben de salvajes y de los equipos de NPC
catcherCatchBuff = 1.2               -- sobre la probabilidad de captura
catcherShinyChance = 3.0             -- % de shiny de lo que aparece cerca de un Catcher (sin el: shinyChance)
catcherShinyRange = {x = 18, y = 14} -- "cerca": algo mas que la pantalla
druidHealBuff = 2.0                 -- Recover, Soft-Boiled, Synthesis y la runa de curar
druidPotionBuff = 1.25              -- pociones
explorerExperienceBuff = 1.1
explorerLootBonus = 0.2              -- +20% de botin

local OPCODE_INTRO = 91
local SCENE_DELAY, LOGIN_DELAY = 4000, 6000
local TEAM_SIZE = 6

function hasProfession(player, name)
	if not player or not player:isPlayer() then
		return false
	end
	local vocation = player:getVocation()
	return vocation ~= nil and vocation:getName() == name
end

function Player.getProfession(self)
	local vocation = self:getVocation()
	local name = vocation and vocation:getName()
	for _, profession in ipairs(PROFESSIONS) do
		if profession == name then
			return name
		end
	end
	return nil
end

function Player.isLeagueChampion(self)
	return self:getStorageValue(quests.indigoLeague.prizes[1].uid) > 0
end

-- % de shiny para algo que aparece en position (hay un Catcher cerca o no)
function catcherShinyChanceOf(player)
	return catcherShinyChance + (catcherElixirBonus and catcherElixirBonus(player) or 0)
end

function getShinyChanceAt(position)
	local range = catcherShinyRange
	local best = shinyChance
	for _, player in ipairs(Game.getSpectators(position, false, true, range.x, range.x, range.y, range.y)) do
		if hasProfession(player, "Catcher") then
			best = math.max(best, catcherShinyChanceOf(player))
		end
	end
	return best
end

function rollShiny(chance)
	return math.random() * 100 < chance
end

-- Explorer: una segunda tirada de cada objeto del botin con el 20% de su probabilidad (de media, +20%).
-- skipId: la piedra del shiny, que corpseloot.lua reparte aparte.
function addExplorerBonusLoot(monsterType, corpse, skipId)
	local ok, loot = pcall(function() return monsterType:getLoot() end)
	if not ok or type(loot) ~= "table" then
		print("WARNING! Explorer: no se puede leer el botin de " .. monsterType:getName())
		return
	end
	local rate = configManager.getNumber(configKeys.RATE_LOOT)
	for _, entry in ipairs(loot) do
		if entry.itemId and entry.itemId ~= skipId
				and math.random() < math.min(1, entry.chance * rate / 100000) * explorerLootBonus then
			local maxCount = entry.maxCount or 1
			corpse:addItem(entry.itemId, maxCount > 1 and math.random(1, maxCount) or 1)
		end
	end
end

-- ===================== Escenas =====================

-- especies del equipo que lleva en el cinturon
local function championTeam(player)
	local team = {}
	local belt = player:getPokemonBelt()
	if belt then
		for slot = 0, belt:getSize() - 1 do
			local ball = belt:getItem(slot)
			local name = ball and ball:isPokeball() and ball:getSpecialAttribute("pokeName")
			if name and #team < TEAM_SIZE then
				team[#team + 1] = name
			end
		end
	end
	if #team == 0 then
		for _, ball in ipairs(player:getPokeballs()) do
			local name = ball:getSpecialAttribute("pokeName")
			if name and #team < TEAM_SIZE then
				team[#team + 1] = name
			end
		end
	end
	return team
end

local function sendScene(player, fields)
	if player:isUsingOtClient() then
		player:sendExtendedOpcode(OPCODE_INTRO, table.concat(fields, "|"))
	end
end

-- mode: "new" (primera eleccion) o "change" (con certificado)
function Player.sendProfessionChoice(self, mode)
	sendScene(self, {"profession", mode, self:getProfession() or ""})
end

-- al ganar la Liga por primera vez (blue.lua). preview: para que un GM la vea sin ganarla
function professionOnLeagueWin(player, preview)
	local team = table.concat(championTeam(player), ",")
	addEvent(function(playerId)
		local champion = Player(playerId)
		if champion then
			sendScene(champion, {"champion", champion:getName(), team, (preview or not champion:getProfession()) and "1" or "0"})
		end
	end, preview and 100 or SCENE_DELAY, player:getId())
end

-- campeones que aun no han elegido (cerraron la escena o ganaron antes de este cambio)
function professionOnLogin(player)
	if professionBarRefresh then
		professionBarRefresh(player) -- sus casillas de la barra
	end
	if player:getProfession() or not player:isLeagueChampion() then
		return
	end
	addEvent(function(playerId)
		local champion = Player(playerId)
		if champion and not champion:getProfession() then
			champion:sendProfessionChoice("new")
		end
	end, LOGIN_DELAY, player:getId())
end

local function description(player, profession)
	return T(player, "prof.desc." .. profession:lower())
end

-- si no se puede, se contesta tambien a la ventana del cliente: sin respuesta se quedaba en "..." y el
-- aviso salia tapado por la propia ventana
local function refuseChoice(player, key)
	player:sendCancelMessage(T(player, key))
	sendScene(player, {"proferror", T(player, key)})
end

local function chooseProfession(player, wanted)
	local profession
	for _, name in ipairs(PROFESSIONS) do
		if name:lower() == (wanted or ""):lower() then
			profession = name
		end
	end
	if not profession then
		return
	end
	local current = player:getProfession()
	if current == profession then
		refuseChoice(player, "prof.same")
		return
	end
	if current then
		if player:getItemCount(PROFESSION_ITEM) < 1 then
			refuseChoice(player, "prof.need_item")
			return
		end
	elseif not player:isLeagueChampion() and not player:getGroup():getAccess() then
		refuseChoice(player, "prof.need_league")
		return
	end
	-- la vida del Pokemon se calcula al sacarlo: se cambia con todos guardados
	-- se guarda solo (en un combate contra un lider o la Liga no se puede)
	if #player:getSummons() > 0 and not player:isDuelingWithNpc() then
		doRemoveSummon(player:getId())
	end
	if #player:getSummons() > 0 then
		refuseChoice(player, "prof.stow")
		return
	end
	if not player:setVocation(profession) then
		print("WARNING! Profession " .. profession .. " no existe en vocations.xml.")
		refuseChoice(player, "prof.failed")
		return
	end
	if current then
		player:removeItem(PROFESSION_ITEM, 1)
	end
	player:getPosition():sendMagicEffect(CONST_ME_MAGIC_GREEN)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "prof.chosen", profession, description(player, profession)))
	if professionBarRefresh then
		professionBarRefresh(player)
	end
	sendScene(player, {"profdone", profession})
end

local function showCurrent(player)
	local current = player:getProfession()
	if current then
		player:sendTextMessage(MESSAGE_INFO_DESCR, T(player, "prof.current", current, description(player, current)))
	elseif player:isLeagueChampion() then
		player:sendProfessionChoice("new")
	else
		player:sendTextMessage(MESSAGE_INFO_DESCR, T(player, "prof.need_league"))
	end
end

-- "pkdprof choose <Profesion>" (la escena del cliente) y "!profesion"
function professionCommand(player, param)
	local command, argument = (param or ""):match("^(%S*)%s*(.-)%s*$")
	if command == "choose" then
		chooseProfession(player, argument)
	else
		showCurrent(player)
	end
end

-- usar el Certificado de profesion: abre la eleccion; solo se gasta al elegir otra
function professionUseCertificate(player)
	if not player:getProfession() then
		showCurrent(player)
	elseif #player:getSummons() > 0 then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "prof.stow"))
	else
		player:sendProfessionChoice("change")
	end
end
