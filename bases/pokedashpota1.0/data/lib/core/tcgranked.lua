-- Clasificatorias de cartas: cola, emparejamiento por Elo, rangos y temporadas. El duelo es el de siempre (tcgduelnet.lua).
--
-- * Se busca con una baraja valida desde la ventana de cartas. Solo se empareja a quien esta en zona segura y libre;
--   mientras tanto la busqueda queda en pausa.
-- * Zona segura: zona protegida del mapa, o a TCG_RANKED_CITY casillas o menos de un Centro Pokemon sin salvajes a la vista
--   (las calles de las ciudades no estan marcadas como zona protegida).
-- * Rival de Elo parecido: el margen crece cada 30 segundos. Los dos tienen que aceptar.
-- * Todos empiezan en 1000. Las 20 primeras partidas de la temporada mueven mas puntos.
-- * Contra trampas: sin apuestas, desconectarse es perder, 3 partidas al dia con el mismo rival y nunca con la misma IP.
-- * Los administradores pueden jugar para probar (tambien con la misma IP), pero esas partidas no puntuan.
--
-- Ordenes (talkaction "tcgduelo clasificatoria ..."): ver | buscar | salir | aceptar | rechazar
-- Al cliente, opcode 97 (ventana de cartas):
--   ranked|temporada|dias que quedan|elo|partidas|victorias|maximo|rango|puesto|elo de la temporada anterior|elo del siguiente rango|partidas esta semana|las que hacen falta|sobres por el rango
--   rtop|puesto|nombre|elo|rango|partidas|victorias|soy yo      rlog|gane|rival|puntos|fecha
-- y opcode 98 (en cualquier momento):
--   rqueue|0 fuera, 1 buscando, 2 en pausa|segundos      rfound|elo del rival|segundos|puntua      rclose
--   rmsg|aviso para la ventana de cartas

TCG_RANKED_START = 1000
TCG_RANKED_FLOOR = 100
TCG_RANKED_NEW_GAMES = 20        -- hasta aqui, K alto
TCG_RANKED_K_NEW = 32
TCG_RANKED_K = 16
TCG_RANKED_MARGIN = 100          -- diferencia de Elo al empezar a buscar...
TCG_RANKED_MARGIN_STEP = 100     -- ...y lo que crece cada TCG_RANKED_MARGIN_SECONDS
TCG_RANKED_MARGIN_SECONDS = 30
TCG_RANKED_SAME_RIVAL = 3        -- partidas al dia contra el mismo rival
TCG_RANKED_ACCEPT_SECONDS = 20
TCG_RANKED_CITY = 60
TCG_RANKED_FIRST_SEASON = 12161  -- las temporadas van de diciembre a enero, de febrero a marzo...

-- Elo minimo de cada rango: Poke Ball, Super Ball, Ultra Ball, Master Ball
tcgRanks = {0, 1100, 1250, 1400}
tcgRankNames = {"Poke Ball", "Super Ball", "Ultra Ball", "Master Ball"}

local queue = {}     -- [id del jugador] = {since, state, order}
local matches = {}   -- [id del jugador] = {players = {id, id}, ok = {}, expires}
local rivals = {}    -- ["dia:guid:guid"] = partidas de hoy entre esos dos
local ticking = false
local order = 0

local function tell(player, ...)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, ...))
end

-- aviso que tambien se lee con la ventana de cartas abierta
local function warn(player, message)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, message)
	player:sendExtendedOpcode(TCG_DUEL_OPCODE, "rmsg|" .. message:gsub("[|\n\r]", " "))
end

local function clean(value)
	return (tostring(value or ""):gsub("[|\n\r]", " "))
end

-- ===================== Base de datos =====================
local function ready()
	if tcgRankedReady then
		return true
	end
	local ok = db.query([[CREATE TABLE IF NOT EXISTS `pkd_tcg_ranked` (
		`season` INT NOT NULL, `player_id` INT NOT NULL, `name` VARCHAR(255) NOT NULL, `elo` INT NOT NULL, `games` INT NOT NULL,
		`wins` INT NOT NULL, `peak` INT NOT NULL, PRIMARY KEY (`season`, `player_id`), KEY `elo` (`season`, `elo`)
	) ENGINE=InnoDB DEFAULT CHARSET=utf8]])
	ok = ok and db.query([[CREATE TABLE IF NOT EXISTS `pkd_tcg_ranked_log` (
		`id` INT NOT NULL AUTO_INCREMENT, `season` INT NOT NULL, `winner` INT NOT NULL, `loser` INT NOT NULL,
		`winner_name` VARCHAR(255) NOT NULL, `loser_name` VARCHAR(255) NOT NULL, `gain` INT NOT NULL, `loss` INT NOT NULL,
		`reason` VARCHAR(16) NOT NULL, `day` INT NOT NULL, `created` INT NOT NULL,
		PRIMARY KEY (`id`), KEY `winner` (`winner`), KEY `loser` (`loser`)
	) ENGINE=InnoDB DEFAULT CHARSET=utf8]])
	tcgRankedReady = ok and true or false
	return tcgRankedReady
end

tcgRankedReadyNow = ready -- para tcgpacks.lua

local function readAll(query, numbers, strings)
	local list = {}
	local resultId = db.storeQuery(query)
	if not resultId then
		return list
	end
	repeat
		local row = {}
		for _, name in ipairs(numbers) do row[name] = result.getNumber(resultId, name) end
		for _, name in ipairs(strings or {}) do row[name] = result.getString(resultId, name) end
		list[#list + 1] = row
	until not result.next(resultId)
	result.free(resultId)
	return list
end

-- ===================== Temporadas y rangos =====================
local function today()
	return tonumber(os.date("%Y%m%d", os.time()))
end

-- numero interno de temporada y dias que le quedan
function tcgRankedSeason()
	local now = os.time()
	local date = os.date("*t", now)
	local months = date.year * 12 + date.month
	local season = math.floor(months / 2)
	-- primer mes de la temporada siguiente
	local nextMonths = (season + 1) * 2 - 1
	local ends = os.time({year = math.floor(nextMonths / 12), month = nextMonths % 12 + 1, day = 1, hour = 0})
	return season, math.max(1, math.ceil((ends - now) / 86400))
end

function tcgRankOf(elo)
	local rank = 1
	for index, minimum in ipairs(tcgRanks) do
		if elo >= minimum then rank = index end
	end
	return rank
end

-- fila del jugador esta temporada (sin guardarla). Quien viene de otra empieza a medio camino entre su Elo y 1000
local function getRow(season, guid)
	local row = readAll("SELECT `elo`, `games`, `wins`, `peak` FROM `pkd_tcg_ranked` WHERE `season` = " .. season .. " AND `player_id` = " .. guid,
		{"elo", "games", "wins", "peak"})[1]
	local before = readAll("SELECT `elo` FROM `pkd_tcg_ranked` WHERE `season` < " .. season .. " AND `player_id` = " .. guid ..
		" ORDER BY `season` DESC LIMIT 1", {"elo"})[1]
	if not row then
		local elo = before and math.floor((before.elo + TCG_RANKED_START) / 2 + 0.5) or TCG_RANKED_START
		row = {elo = elo, games = 0, wins = 0, peak = elo}
	end
	row.before = before and before.elo or 0
	return row
end

local function saveRow(season, guid, name, row)
	return db.query("INSERT INTO `pkd_tcg_ranked` (`season`, `player_id`, `name`, `elo`, `games`, `wins`, `peak`) VALUES (" .. season .. ", " .. guid .. ", " ..
		db.escapeString(name) .. ", " .. row.elo .. ", " .. row.games .. ", " .. row.wins .. ", " .. row.peak ..
		") ON DUPLICATE KEY UPDATE `name` = VALUES(`name`), `elo` = VALUES(`elo`), `games` = VALUES(`games`), `wins` = VALUES(`wins`), `peak` = VALUES(`peak`)")
end

-- ===================== Puntos =====================
local function expected(mine, other)
	return 1 / (1 + 10 ^ ((other - mine) / 400))
end

local function kOf(row)
	return row.games < TCG_RANKED_NEW_GAMES and TCG_RANKED_K_NEW or TCG_RANKED_K
end

-- puntos que gana uno y pierde el otro (cada uno con su propia K)
function tcgEloChange(winner, loser)
	local gain = math.max(1, math.floor(kOf(winner) * (1 - expected(winner.elo, loser.elo)) + 0.5))
	local loss = math.max(1, math.floor(kOf(loser) * expected(loser.elo, winner.elo) + 0.5))
	return gain, math.min(loss, math.max(0, loser.elo - TCG_RANKED_FLOOR))
end

local function rivalKey(a, b)
	return today() .. ":" .. math.min(a, b) .. ":" .. math.max(a, b)
end

local function gamesToday(a, b)
	local key = rivalKey(a, b)
	if not rivals[key] then
		local row = readAll("SELECT COUNT(*) AS `n` FROM `pkd_tcg_ranked_log` WHERE `day` = " .. today() .. " AND ((`winner` = " .. a .. " AND `loser` = " .. b ..
			") OR (`winner` = " .. b .. " AND `loser` = " .. a .. "))", {"n"})[1]
		rivals[key] = row and row.n or 0
	end
	return rivals[key]
end

local topCache = {}

-- lo llama tcgduelnet.lua una sola vez, cuando el duelo ya tiene ganador. Todo o nada.
function tcgRankedSettle(duel, try)
	local ranked = duel.ranked
	if not ranked.counts then
		return
	end
	local w = duel.d.over.winner
	local l = 3 - w
	local season = tcgRankedSeason()
	local rows = {getRow(season, ranked.guids[1]), getRow(season, ranked.guids[2])}
	local gain, loss = tcgEloChange(rows[w], rows[l])
	rows[w].elo, rows[w].wins = rows[w].elo + gain, rows[w].wins + 1
	rows[l].elo = rows[l].elo - loss
	for i = 1, 2 do
		rows[i].games = rows[i].games + 1
		rows[i].peak = math.max(rows[i].peak, rows[i].elo)
	end
	local ok = db.query("START TRANSACTION")
	if ok then
		for i = 1, 2 do
			ok = ok and saveRow(season, ranked.guids[i], ranked.names[i], rows[i])
		end
		ok = ok and db.query("INSERT INTO `pkd_tcg_ranked_log` (`season`, `winner`, `loser`, `winner_name`, `loser_name`, `gain`, `loss`, `reason`, `day`, `created`) VALUES (" ..
			season .. ", " .. ranked.guids[w] .. ", " .. ranked.guids[l] .. ", " .. db.escapeString(ranked.names[w]) .. ", " .. db.escapeString(ranked.names[l]) .. ", " ..
			gain .. ", " .. loss .. ", " .. db.escapeString(duel.d.over.reason) .. ", " .. today() .. ", " .. os.time() .. ")")
		ok = ok and db.query("COMMIT")
		if not ok then db.query("ROLLBACK") end
	end
	if not ok then
		-- base de datos caida: se reintenta
		if (try or 1) < 60 then addEvent(tcgRankedSettle, 10000, duel, (try or 1) + 1) end
		return
	end
	rivals[rivalKey(ranked.guids[1], ranked.guids[2])] = nil
	topCache = {}
	ranked.result = {
		[w] = {gain, rows[w].elo, tcgRankOf(rows[w].elo - gain), tcgRankOf(rows[w].elo)},
		[l] = {-loss, rows[l].elo, tcgRankOf(rows[l].elo + loss), tcgRankOf(rows[l].elo)},
	}
end

-- lineas para la ventana del duelo: ranked|mi elo|elo del rival|puntua    elo|puntos|elo|rango antes|rango ahora
function tcgRankedLines(duel, me)
	local ranked = duel.ranked
	local out = {"ranked|" .. ranked.elo[me] .. "|" .. ranked.elo[3 - me] .. "|" .. (ranked.counts and 1 or 0)}
	if ranked.result then
		out[2] = "elo|" .. table.concat(ranked.result[me], "|")
	end
	return out
end

-- ===================== Lo que ve el cliente =====================
local function top(season)
	if not topCache.time or topCache.season ~= season or os.time() - topCache.time > 30 then
		topCache = {season = season, time = os.time(), rows = readAll("SELECT `player_id`, `name`, `elo`, `games`, `wins` FROM `pkd_tcg_ranked` WHERE `season` = " .. season ..
			" AND `games` > 0 ORDER BY `elo` DESC, `wins` DESC, `player_id` LIMIT 10", {"player_id", "elo", "games", "wins"}, {"name"})}
	end
	return topCache.rows
end

local function sendQueue(player)
	local entry = queue[player:getId()]
	player:sendExtendedOpcode(TCG_DUEL_OPCODE, "rqueue|" .. (entry and entry.state or 0) .. "|" .. (entry and os.time() - entry.since or 0))
end

function Player.sendTcgRanked(self)
	if not ready() then
		return
	end
	local season, days = tcgRankedSeason()
	local guid = self:getGuid()
	local row = getRow(season, guid)
	local place = 0
	if row.games > 0 then
		local above = readAll("SELECT COUNT(*) AS `n` FROM `pkd_tcg_ranked` WHERE `season` = " .. season .. " AND `games` > 0 AND (`elo` > " .. row.elo ..
			" OR (`elo` = " .. row.elo .. " AND (`wins` > " .. row.wins .. " OR (`wins` = " .. row.wins .. " AND `player_id` < " .. guid .. "))))", {"n"})[1]
		place = (above and above.n or 0) + 1
	end
	local rank = tcgRankOf(row.elo)
	local out = {table.concat({"ranked", season - TCG_RANKED_FIRST_SEASON, days, row.elo, row.games, row.wins, row.peak, rank, place, row.before, tcgRanks[rank + 1] or 0,
		tcgWeekGames(guid), TCG_WEEK_GAMES, tcgWeekPacks[rank]}, "|")}
	for index, r in ipairs(top(season)) do
		out[#out + 1] = table.concat({"rtop", index, clean(r.name), r.elo, tcgRankOf(r.elo), r.games, r.wins, r.player_id == guid and 1 or 0}, "|")
	end
	for _, g in ipairs(readAll("SELECT `winner`, `winner_name`, `loser_name`, `gain`, `loss`, `created` FROM `pkd_tcg_ranked_log` WHERE `season` = " .. season ..
		" AND (`winner` = " .. guid .. " OR `loser` = " .. guid .. ") ORDER BY `id` DESC LIMIT 10", {"winner", "gain", "loss", "created"}, {"winner_name", "loser_name"})) do
		local won = g.winner == guid
		out[#out + 1] = table.concat({"rlog", won and 1 or 0, clean(won and g.loser_name or g.winner_name), won and g.gain or -g.loss, os.date("%d/%m %H:%M", g.created)}, "|")
	end
	self:sendExtendedOpcode(TCG_OPCODE, table.concat(out, "\n"))
	sendQueue(self)
end

-- ===================== Cola =====================
local function isStaff(player)
	return player:getGroup():getAccess()
end

local function inSafeZone(player)
	local position = player:getPosition()
	local tile = Tile(position)
	if tile and tile:hasFlag(TILESTATE_PROTECTIONZONE) then
		return true
	end
	local inCity = false
	for _, center in ipairs(getPokemonCenters()) do
		if math.abs(center.x - position.x) <= TCG_RANKED_CITY and math.abs(center.y - position.y) <= TCG_RANKED_CITY then
			inCity = true
			break
		end
	end
	if not inCity then
		return false
	end
	for _, creature in ipairs(Game.getSpectators(position, false, false, 9, 9, 7, 7)) do
		if creature:isMonster() and not creature:getMaster() then
			return false
		end
	end
	return true
end

local function isFree(player)
	return not player:isInTcgDuel() and not player:isInTcgBet() and not player:isInTcgTour() and not matches[player:getId()]
end

local function leave(player)
	if queue[player:getId()] then
		queue[player:getId()] = nil
		sendQueue(player)
	end
end

local function closeMatch(match, reason, notId)
	for i = 1, 2 do
		local id = match.players[i]
		if matches[id] == match then matches[id] = nil end
		local player = Player(id)
		if player then
			player:sendExtendedOpcode(TCG_DUEL_OPCODE, "rclose")
			if reason and id ~= notId then tell(player, reason) end
		end
	end
end

local function canMeet(a, b)
	if isStaff(a.player) or isStaff(b.player) then
		return true
	end
	return a.player:getIp() ~= b.player:getIp() and gamesToday(a.player:getGuid(), b.player:getGuid()) < TCG_RANKED_SAME_RIVAL
end

local function margin(entry)
	return TCG_RANKED_MARGIN + TCG_RANKED_MARGIN_STEP * math.floor((os.time() - entry.since) / TCG_RANKED_MARGIN_SECONDS)
end

local function propose(a, b)
	local match = {
		players = {a.player:getId(), b.player:getId()}, guids = {a.player:getGuid(), b.player:getGuid()},
		elo = {a.entry.elo, b.entry.elo}, ok = {}, expires = os.time() + TCG_RANKED_ACCEPT_SECONDS,
		counts = not isStaff(a.player) and not isStaff(b.player),
	}
	for i, who in ipairs({a, b}) do
		matches[match.players[i]] = match
		who.player:sendExtendedOpcode(TCG_DUEL_OPCODE, "rfound|" .. match.elo[3 - i] .. "|" .. TCG_RANKED_ACCEPT_SECONDS .. "|" .. (match.counts and 1 or 0))
	end
end

local function pairUp()
	local waiting = {}
	for id, entry in pairs(queue) do
		local player = Player(id)
		if not player then
			queue[id] = nil
		elseif not matches[id] then
			local state = isFree(player) and inSafeZone(player) and 1 or 2
			if state ~= entry.state then
				entry.state = state
				sendQueue(player)
			end
			if state == 1 then waiting[#waiting + 1] = {player = player, entry = entry} end
		end
	end
	-- primero quien lleva mas tiempo; se le busca el mas parecido
	table.sort(waiting, function(a, b) return a.entry.order < b.entry.order end)
	for i, a in ipairs(waiting) do
		if not matches[a.player:getId()] then
			local candidates = {}
			for j = i + 1, #waiting do
				local b = waiting[j]
				local gap = math.abs(a.entry.elo - b.entry.elo)
				if not matches[b.player:getId()] and gap <= math.max(margin(a.entry), margin(b.entry)) then
					candidates[#candidates + 1] = {who = b, gap = gap}
				end
			end
			table.sort(candidates, function(x, y)
				if x.gap ~= y.gap then return x.gap < y.gap end
				return x.who.entry.order < y.who.entry.order
			end)
			for _, c in ipairs(candidates) do
				if canMeet(a, c.who) then
					propose(a, c.who)
					break
				end
			end
		end
	end
end

-- quien no acepta a tiempo sale de la cola; el otro sigue buscando con el tiempo que llevaba
local function checkMatches()
	local seen = {}
	for id, match in pairs(matches) do seen[match] = true end
	for match in pairs(seen) do
		if os.time() >= match.expires then
			closeMatch(match)
			for i = 1, 2 do
				local player = Player(match.players[i])
				if player then
					if match.ok[i] then
						tell(player, "tcgrank.rival_no")
					else
						leave(player)
						tell(player, "tcgrank.missed")
					end
				end
			end
		end
	end
end

local function tick()
	checkMatches()
	pairUp()
	if next(queue) or next(matches) then
		addEvent(tick, 2000)
	else
		ticking = false
	end
end

local function join(player)
	if queue[player:getId()] then
		return sendQueue(player)
	end
	if not ready() then
		return warn(player, T(player, "tcgrank.closed"))
	end
	if player:isInTcgDuel() or player:isInTcgBet() then
		return warn(player, T(player, "tcgduel.already"))
	end
	if player:isInTcgTour() then
		return warn(player, T(player, "tour.playing"))
	end
	local problem = player:getTcgDeckProblem(player:getActiveTcgDeckId())
	if problem then
		return warn(player, problem)
	end
	if not inSafeZone(player) then
		return warn(player, T(player, "tcgrank.zone"))
	end
	order = order + 1
	queue[player:getId()] = {since = os.time(), state = 1, order = order, elo = getRow(tcgRankedSeason(), player:getGuid()).elo}
	sendQueue(player)
	if isStaff(player) then
		tell(player, "tcgrank.staff")
	end
	if not ticking then
		ticking = true
		addEvent(tick, 1000)
	end
end

local function accept(player)
	local match = matches[player:getId()]
	if not match then
		return player:sendExtendedOpcode(TCG_DUEL_OPCODE, "rclose")
	end
	match.ok[match.players[1] == player:getId() and 1 or 2] = true
	if not (match.ok[1] and match.ok[2]) then
		return
	end
	local both = {Player(match.players[1]), Player(match.players[2])}
	closeMatch(match)
	-- lo que ha podido cambiar mientras aceptaban
	local failed = false
	for i = 1, 2 do
		local other = both[i]
		local problem = other and (not isFree(other) and T(other, "tcgduel.already") or not inSafeZone(other) and T(other, "tcgrank.zone")
			or other:getTcgDeckProblem(other:getActiveTcgDeckId()))
		if not other or problem then
			failed = true
			if other then
				leave(other)
				warn(other, problem)
			end
			if both[3 - i] then tell(both[3 - i], "tcgrank.rival_no") end
		end
	end
	if failed then
		return
	end
	leave(both[1])
	leave(both[2])
	tcgStartDuel(both[1], both[2], nil, {
		guids = match.guids, names = {both[1]:getName(), both[2]:getName()}, elo = match.elo, counts = match.counts,
	})
end

local function reject(player)
	local match = matches[player:getId()]
	if match then
		closeMatch(match, "tcgrank.rival_no", player:getId())
	end
	leave(player)
end

function tcgRankedCommand(player, cmd)
	if cmd == "ver" then
		player:sendTcgRanked()
	elseif cmd == "buscar" then
		join(player)
	elseif cmd == "salir" or cmd == "rechazar" then
		reject(player)
	elseif cmd == "aceptar" then
		accept(player)
	end
end

-- creaturescripts/scripts/logout.lua (via tcgDuelOnLogout)
function tcgRankedOnLogout(player)
	local id = player:getId()
	if matches[id] then
		closeMatch(matches[id], "tcgrank.rival_no", id)
	end
	queue[id] = nil
end
