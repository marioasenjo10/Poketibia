-- Sobres de cartas TCG: como se ganan, que traen y como se abren (cliente: modules/game_tcgcards, boton Sobres).
--
-- * No son objetos de la mochila: se cuentan en el archivador (storage), igual que las cartas. No se venden ni se cambian.
-- * Se ganan con: cada lider de gimnasio (1, solo la primera vez), las clasificatorias de la semana segun el rango,
--   el premio diario (dailyreward.lua) y lo que llame a tcgGivePacks (torneos...).
-- * Traen 5 cartas libres: 2 comunes, 1 poco comun, 1 de entrenador y 1 rara o mejor.
-- * El reparto semanal se escribe entero en una sola transaccion, y cada jugador lo recibe al estar conectado. La marca
--   TCG_PACKS_ROW se guarda con el jugador: si el servidor cae a mitad, no se pierde ni se entrega dos veces.
--
-- Cliente (opcode 97):  packs|<cuantos>      opened|<quedan>|<carta>:<nueva 1/0>:<rareza>,...
-- Orden oculta: tcgalbum sobre

TCG_PACKS_STORAGE = 97800        -- sobres sin abrir
TCG_PACKS_ROW = 97801            -- ultima fila de pkd_tcg_packs entregada
TCG_PACKS_BADGE = 97810          -- 97810 + numero de medalla (badgeBonuses, progression.lua) = ya cobrada

-- quinta carta del sobre, en %
tcgPackTop = {
	{key = "special", chance = 1},   -- ilustracion especial o dorada
	{key = "art", chance = 4},       -- full art o ilustracion
	{key = "double", chance = 20},   -- ex
	{key = "rare", chance = 75},
}

tcgWeekPacks = {1, 2, 3, 4}      -- sobres segun el rango: Poke Ball, Super Ball, Ultra Ball y Master Ball
TCG_WEEK_GAMES = 5               -- partidas clasificatorias que hay que jugar en la semana

-- ===================== Contenido =====================
local pools

local function loadPools()
	pools = {common = {}, uncommon = {}, trainer = {}, rare = {}, double = {}, art = {}, special = {}}
	for n, card in pairs(tcgCards) do
		local key = card.artKey
		if not key then
			key = card.trainerType and "trainer" or pools[card.rarityKey] and card.rarityKey or nil
		end
		if key then
			table.insert(pools[key], n)
		end
	end
	for _, pool in pairs(pools) do
		table.sort(pool)
	end
end

local function pick(key)
	local pool = pools[key]
	return pool[math.random(#pool)]
end

function tcgRandomPack()
	if not pools then
		loadPools()
	end
	local roll, top = math.random() * 100, "rare"
	for _, entry in ipairs(tcgPackTop) do
		if roll < entry.chance then
			top = entry.key
			break
		end
		roll = roll - entry.chance
	end
	return {pick("common"), pick("common"), pick("uncommon"), pick("trainer"), pick(top)}
end

-- ===================== Sobres del jugador =====================
function Player.getTcgPacks(self)
	return math.max(0, self:getStorageValue(TCG_PACKS_STORAGE))
end

function Player.sendTcgPacks(self)
	self:sendExtendedOpcode(TCG_OPCODE, "packs|" .. self:getTcgPacks())
end

-- reason: clave del texto (packs.*) y sus datos
function tcgGivePacks(player, count, reason, ...)
	player:setStorageValue(TCG_PACKS_STORAGE, player:getTcgPacks() + count)
	if reason then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, reason, count, ...))
	end
	player:sendTcgPacks()
end

function tcgOpenPack(player)
	local count = player:getTcgPacks()
	if not TCG_ENABLED or count < 1 then
		return player:sendTcgPacks()
	end
	player:setStorageValue(TCG_PACKS_STORAGE, count - 1)
	local out = {}
	for _, n in ipairs(tcgRandomPack()) do
		local new = player:getTcgCount(n) == 0
		tcgAddCard(player, n, true)
		out[#out + 1] = n .. ":" .. (new and 1 or 0) .. ":" .. (tcgCards[n].artKey or tcgCards[n].rarityKey)
	end
	-- se guarda ya: el sobre gastado y sus cartas van juntos
	tcgSaveNow(player)
	player:sendExtendedOpcode(TCG_OPCODE, "opened|" .. (count - 1) .. "|" .. table.concat(out, ","))
end

-- ===================== Lideres de gimnasio =====================
-- da el sobre de cada medalla que tenga y no haya cobrado (al ganarla, y al entrar para las que ya tuviera)
function tcgCheckBadgePacks(player)
	if not TCG_ENABLED then
		return
	end
	local won = 0
	for index, bonus in ipairs(badgeBonuses) do
		local quest = quests[bonus.badge]
		if quest and player:getStorageValue(quest.prizes[1].uid) > 0 and player:getStorageValue(TCG_PACKS_BADGE + index) < 1 then
			player:setStorageValue(TCG_PACKS_BADGE + index, 1)
			won = won + 1
		end
	end
	if won > 0 then
		tcgGivePacks(player, won, "packs.badge")
	end
end

-- ===================== Clasificatorias de la semana =====================
local function ready()
	if tcgPacksReady then
		return true
	end
	local ok = db.query([[CREATE TABLE IF NOT EXISTS `pkd_tcg_weeks` (
		`week` INT NOT NULL, `paid` INT NOT NULL, PRIMARY KEY (`week`)
	) ENGINE=InnoDB DEFAULT CHARSET=utf8]])
	ok = ok and db.query([[CREATE TABLE IF NOT EXISTS `pkd_tcg_packs` (
		`id` INT NOT NULL AUTO_INCREMENT, `player_id` INT NOT NULL, `count` INT NOT NULL, `rank` INT NOT NULL, `created` INT NOT NULL,
		PRIMARY KEY (`id`), KEY `player_id` (`player_id`)
	) ENGINE=InnoDB DEFAULT CHARSET=utf8]])
	tcgPacksReady = ok and true or false
	return tcgPacksReady
end

tcgPacksReadyNow = ready -- para dailyreward.lua

-- primer segundo de la semana (lunes a las 00:00) de esa fecha
local function weekStart(time)
	local date = os.date("*t", time)
	return os.time({year = date.year, month = date.month, day = date.day - (date.wday + 5) % 7, hour = 0})
end

local function readAll(query, columns)
	local list = {}
	local resultId = db.storeQuery(query)
	if not resultId then
		return list
	end
	repeat
		local row = {}
		for _, name in ipairs(columns) do row[name] = result.getNumber(resultId, name) end
		list[#list + 1] = row
	until not result.next(resultId)
	result.free(resultId)
	return list
end

-- entrega lo que tenga pendiente
function tcgDeliverPacks(player)
	if not ready() then
		return
	end
	local guid = player:getGuid()
	local rows = readAll("SELECT `id`, `count`, `rank` FROM `pkd_tcg_packs` WHERE `player_id` = " .. guid .. " ORDER BY `id`", {"id", "count", "rank"})
	if #rows == 0 then
		return
	end
	for _, row in ipairs(rows) do
		if row.id > player:getStorageValue(TCG_PACKS_ROW) then
			player:setStorageValue(TCG_PACKS_ROW, row.id)
			-- rango 0: premio diario (dailyreward.lua)
			if row.rank == 0 then
				tcgGivePacks(player, row.count, "packs.daily")
			else
				tcgGivePacks(player, row.count, "packs.week", tcgRankNames[row.rank] or "?")
			end
		end
	end
	if tcgSaveNow(player) then
		db.query("DELETE FROM `pkd_tcg_packs` WHERE `player_id` = " .. guid .. " AND `id` <= " .. rows[#rows].id)
	end
end

local function payWeek(start, finish)
	if not db.query("START TRANSACTION") then
		return false
	end
	-- la clave primaria impide pagar dos veces la misma semana
	local ok = db.query("INSERT INTO `pkd_tcg_weeks` (`week`, `paid`) VALUES (" .. start .. ", " .. os.time() .. ")")
	if ok then
		local played = readAll("SELECT `g`.`player_id` AS `player_id`, COUNT(*) AS `games` FROM (SELECT `winner` AS `player_id` FROM `pkd_tcg_ranked_log` WHERE `created` >= " .. start ..
			" AND `created` < " .. finish .. " UNION ALL SELECT `loser` FROM `pkd_tcg_ranked_log` WHERE `created` >= " .. start .. " AND `created` < " .. finish ..
			") `g` GROUP BY `g`.`player_id` HAVING COUNT(*) >= " .. TCG_WEEK_GAMES, {"player_id", "games"})
		for _, entry in ipairs(played) do
			local row = readAll("SELECT `elo` FROM `pkd_tcg_ranked` WHERE `player_id` = " .. entry.player_id .. " ORDER BY `season` DESC LIMIT 1", {"elo"})[1]
			local rank = tcgRankOf(row and row.elo or 0)
			ok = ok and db.query("INSERT INTO `pkd_tcg_packs` (`player_id`, `count`, `rank`, `created`) VALUES (" .. entry.player_id .. ", " ..
				tcgWeekPacks[rank] .. ", " .. rank .. ", " .. os.time() .. ")")
		end
	end
	if ok and db.query("COMMIT") then
		return true
	end
	db.query("ROLLBACK")
	return false
end

-- paga las semanas terminadas que falten (como mucho las 4 ultimas, por si el servidor ha estado apagado)
function tcgCheckWeeks()
	if not TCG_ENABLED or not ready() or not tcgRankedReadyNow() then
		return
	end
	local current = weekStart(os.time())
	local paid = false
	for back = 4, 1, -1 do
		local start = weekStart(current - (back * 7 - 3) * 86400)
		local finish = weekStart(start + 10 * 86400)
		if #readAll("SELECT `week` FROM `pkd_tcg_weeks` WHERE `week` = " .. start, {"week"}) == 0 then
			paid = payWeek(start, finish) or paid
		end
	end
	if paid then
		for _, player in ipairs(Game.getPlayers()) do
			tcgDeliverPacks(player)
		end
	end
end

local function weekTimer()
	tcgCheckWeeks()
	addEvent(weekTimer, 10 * 60 * 1000)
end

-- partidas que lleva esta semana, para la ventana
function tcgWeekGames(guid)
	local row = readAll("SELECT COUNT(*) AS `n` FROM `pkd_tcg_ranked_log` WHERE `created` >= " .. weekStart(os.time()) ..
		" AND (`winner` = " .. guid .. " OR `loser` = " .. guid .. ")", {"n"})[1]
	return row and row.n or 0
end

-- creaturescripts/scripts/login.lua
function tcgPacksOnLogin(player)
	if not TCG_ENABLED then
		return
	end
	if not tcgWeekTimerOn then
		tcgWeekTimerOn = true -- global: un /reload no pone otro reloj
		weekTimer()
	end
	tcgCheckOwnedCards(player)
	tcgCheckBadgePacks(player)
	tcgDeliverPacks(player)
	player:sendTcgPacks()
	if player:getTcgPacks() > 0 then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "packs.waiting", player:getTcgPacks()))
	end
end
