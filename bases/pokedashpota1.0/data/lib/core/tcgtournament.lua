-- Torneos de cartas en el Salon de Torneos (isla del piso 10, portal en la zona de pesca).
-- El duelo es el de siempre (tcgduelnet.lua): aqui estan la inscripcion, los cruces, las mesas, los descansos y los premios.
--
-- * La inscripcion se abre TCG_TOUR.open segundos antes, en el mostrador (NPC Carlota) o en el cuadro de la sala.
-- * La baraja con la que te apuntas queda fija hasta el final.
-- * En cada ronda hay que estar dentro del salon: el servidor te sienta en tu mesa. Quien no este, pierde ese duelo.
-- * Si no sois 4, 8 o 16, algunos pasan la primera ronda sin jugar.
-- * Quien no juega puede ver cualquier duelo en directo; las manos nunca se ensenan.
-- * Los premios se escriben todos en una transaccion y cada uno los recibe al estar conectado. La marca TCG_TOUR_ROW se
--   guarda con el jugador: si el servidor cae, no se pierden ni se dan dos veces. Si cae a mitad de torneo, se anula.
--
-- Ordenes (talkaction "tcgduelo torneo ..."): ver | cerrar | apuntarse | salir | mirar <n> | dejar
-- Administrador: /torneo (talkactions/scripts/torneo.lua)
-- Al cliente (opcode 98):
--   tour|estado|tipo|segundos|apuntado|jugadores|maximo|minimo|ronda|en el salon|admite prestadas|sin premios
--     estado: 0 nada, 1 inscripcion, 2 aviso de ronda, 3 jugando, 4 descanso, 5 terminado
--   tp|nombre|eliminado|soy yo      tprize|puesto|sobres|dinero
--   tm|ronda|numero|nombre 1|nombre 2|premios 1|premios 2|ganador 0-2|en juego|mesa (9 = final)
--   tnext|tipo|fecha    tmsg|aviso para la ventana

-- ===================== Lo que se puede cambiar =====================
TCG_TOUR = {
	open = 15 * 60,      -- la inscripcion se abre estos segundos antes
	min = 4,             -- con menos jugadores, se cancela
	max = 16,
	call = 15,           -- aviso antes de sentar a cada pareja
	rest = 45,           -- descanso entre rondas
	duel = 12 * 60,      -- lo maximo que dura un duelo; luego gana quien va por delante
	podium = 60,
}

-- PROVISIONAL: horas del servidor. wday: 1 domingo ... 7 sabado (sin wday, todos los dias)
tcgTourSchedule = {
	{kind = "daily", hour = 21, min = 0},
	{kind = "weekly", hour = 18, min = 0, wday = 7},
}

-- PROVISIONAL: loan = se puede jugar con una baraja prestada. Premios del 1.o, el 2.o y los dos semifinalistas
-- (estos ultimos, solo con 8 jugadores o mas). Cada premio: packs = sobres, money = dinero
tcgTourKinds = {
	daily = {loan = true, prizes = {{packs = 3}, {packs = 2}, {packs = 1}}},
	weekly = {loan = false, prizes = {{packs = 6}, {packs = 4}, {packs = 2}}},
}

-- ===================== El salon =====================
TCG_TOUR_ROW = 97900 -- storage: ultimo premio entregado

local HALL = {x1 = 473, y1 = 1419, x2 = 526, y2 = 1458, z = 10}
local tables = {}    -- {silla azul, silla roja}; la 9 es la de la final
for _, y in ipairs({1431, 1434, 1438, 1442}) do
	for _, x in ipairs({486, 500}) do
		tables[#tables + 1] = {Position(x - 1, y + 1, 10), Position(x + 3, y + 1, 10)}
	end
end
tables[9] = {Position(491, 1437, 10), Position(497, 1437, 10)}

local STATES = {open = 1, call = 2, play = 3, rest = 4, done = 5}
local BOT_NAMES = {"Kira", "Bruno", "Lola", "Tomas", "Hugo", "Nora", "Ivan", "Alba", "Dani", "Sara", "Leo", "Marta", "Ruben", "Ines", "Pablo", "Noa"}

local tour = nil         -- torneo en marcha
local lastKey = nil      -- para no abrir dos veces el de la misma hora
local viewers = {}       -- [id del jugador] = tiene la ventana abierta
local watching = {}      -- [id del jugador] = duelo que mira
local dirty = false

local function clean(value)
	return (tostring(value or ""):gsub("[|\n\r]", " "))
end

local function tell(player, ...)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, ...))
end

local function warn(player, ...)
	player:sendExtendedOpcode(TCG_DUEL_OPCODE, "tmsg|" .. clean(T(player, ...)))
end

local function inHall(player)
	local p = player:getPosition()
	return p.z == HALL.z and p.x >= HALL.x1 and p.x <= HALL.x2 and p.y >= HALL.y1 and p.y <= HALL.y2
end

local function isStaff(player)
	return player:getGroup():getAccess()
end

local function entryOf(player)
	if not tour then return nil end
	local guid = player:getGuid()
	for _, entry in ipairs(tour.entries) do
		if entry.guid == guid then return entry end
	end
	return nil
end

local function online(entry)
	return entry.guid and Player(entry.name) or nil
end

-- apuntado, el torneo ha empezado y sigue vivo: no puede ponerse con otros duelos
function Player.isInTcgTour(self)
	local entry = tour and tour.state ~= "open" and tour.state ~= "done" and entryOf(self)
	return entry and not entry.out or false
end

local function roundKey(matches)
	return "tour.round" .. math.min(16, matches * 2)
end

-- ===================== Base de datos =====================
local function ready()
	if tcgTourReady then
		return true
	end
	local ok = db.query([[CREATE TABLE IF NOT EXISTS `pkd_tcg_tours` (
		`id` INT NOT NULL AUTO_INCREMENT, `kind` VARCHAR(16) NOT NULL, `players` INT NOT NULL, `winner` VARCHAR(255) NOT NULL,
		`second` VARCHAR(255) NOT NULL, `created` INT NOT NULL, PRIMARY KEY (`id`)
	) ENGINE=InnoDB DEFAULT CHARSET=utf8]])
	ok = ok and db.query([[CREATE TABLE IF NOT EXISTS `pkd_tcg_tour_prizes` (
		`id` INT NOT NULL AUTO_INCREMENT, `player_id` INT NOT NULL, `place` INT NOT NULL, `packs` INT NOT NULL, `money` INT NOT NULL,
		`created` INT NOT NULL, PRIMARY KEY (`id`), KEY `player_id` (`player_id`)
	) ENGINE=InnoDB DEFAULT CHARSET=utf8]])
	tcgTourReady = ok and true or false
	return tcgTourReady
end

-- entrega los premios pendientes (al ganarlos, o al entrar si no estaba conectado)
function tcgTourDeliver(player)
	if not TCG_ENABLED or not ready() then
		return
	end
	local rows = {}
	local resultId = db.storeQuery("SELECT `id`, `place`, `packs`, `money` FROM `pkd_tcg_tour_prizes` WHERE `player_id` = " .. player:getGuid() .. " ORDER BY `id`")
	if not resultId then
		return
	end
	repeat
		local row = {}
		for _, name in ipairs({"id", "place", "packs", "money"}) do row[name] = result.getNumber(resultId, name) end
		rows[#rows + 1] = row
	until not result.next(resultId)
	result.free(resultId)
	for _, row in ipairs(rows) do
		if row.id > player:getStorageValue(TCG_TOUR_ROW) then
			player:setStorageValue(TCG_TOUR_ROW, row.id)
			if row.packs > 0 then
				tcgGivePacks(player, row.packs, "tour.prize_packs", row.place)
			end
			if row.money > 0 then
				player:addMoney(row.money)
				tell(player, "tour.prize_money", row.money, row.place)
			end
		end
	end
	if tcgSaveNow(player) then
		db.query("DELETE FROM `pkd_tcg_tour_prizes` WHERE `player_id` = " .. player:getGuid() .. " AND `id` <= " .. rows[#rows].id)
	end
end

-- places: {{entrada, puesto}, ...}. Todo o nada; si falla la base de datos, se reintenta
local function pay(kind, count, places, names, try)
	local ok = ready() and db.query("START TRANSACTION")
	if ok then
		ok = db.query("INSERT INTO `pkd_tcg_tours` (`kind`, `players`, `winner`, `second`, `created`) VALUES (" .. db.escapeString(kind) .. ", " .. count .. ", " ..
			db.escapeString(names[1]) .. ", " .. db.escapeString(names[2]) .. ", " .. os.time() .. ")")
		for _, place in ipairs(places) do
			local prize = tcgTourKinds[kind].prizes[place[2]]
			if ok and prize and place[1].guid then
				ok = db.query("INSERT INTO `pkd_tcg_tour_prizes` (`player_id`, `place`, `packs`, `money`, `created`) VALUES (" .. place[1].guid .. ", " .. place[2] .. ", " ..
					(prize.packs or 0) .. ", " .. (prize.money or 0) .. ", " .. os.time() .. ")")
			end
		end
		ok = ok and db.query("COMMIT")
		if not ok then db.query("ROLLBACK") end
	end
	if not ok then
		if (try or 1) < 60 then addEvent(pay, 10000, kind, count, places, names, (try or 1) + 1) end
		return
	end
	for _, place in ipairs(places) do
		local player = online(place[1])
		if player then tcgTourDeliver(player) end
	end
end

-- ===================== Lo que ve el cliente =====================
-- proximo torneo del calendario: entrada y hora
local function nextSlot(now)
	local best, bestTime
	local date = os.date("*t", now)
	for _, slot in ipairs(tcgTourSchedule) do
		for ahead = 0, 7 do
			local time = os.time({year = date.year, month = date.month, day = date.day + ahead, hour = slot.hour, min = slot.min, sec = 0})
			if time > now and (not slot.wday or os.date("*t", time).wday == slot.wday) then
				if not bestTime or time < bestTime then best, bestTime = slot, time end
				break
			end
		end
	end
	return best, bestTime
end

local function sendTour(player)
	local out = {}
	local function line(...)
		local parts = {...}
		for i = 1, #parts do parts[i] = clean(parts[i]) end
		out[#out + 1] = table.concat(parts, "|")
	end
	local here = inHall(player) and 1 or 0
	if not tour then
		line("tour", 0, "", 0, 0, 0, TCG_TOUR.max, TCG_TOUR.min, "", here, 1, 0)
	else
		local mine = entryOf(player)
		local round = tour.round and T(player, roundKey(#tour.rounds[tour.round])) or ""
		line("tour", STATES[tour.state], T(player, "tour.kind_" .. tour.kind), math.max(0, (tour.nextAt or 0) - os.time()), mine and 1 or 0, #tour.entries, TCG_TOUR.max,
			TCG_TOUR.min, round, here, tcgTourKinds[tour.kind].loan and 1 or 0, tour.test and 1 or 0)
		for _, entry in ipairs(tour.entries) do
			line("tp", entry.name, entry.out and 1 or 0, entry == mine and 1 or 0)
		end
		for r, matches in ipairs(tour.rounds) do
			for index, match in ipairs(matches) do
				line("tm", r, index, match.a and match.a.name or "", match.b and match.b.name or match.bye and "-" or "", match.score[1], match.score[2],
					match.winner and (match.winner == match.a and 1 or 2) or 0, match.live and 1 or 0, match.table or 0)
			end
		end
	end
	local kind = tour and tour.kind or (nextSlot(os.time()) or {}).kind
	if kind then
		for place, prize in ipairs(tcgTourKinds[kind].prizes) do
			line("tprize", place, prize.packs or 0, prize.money or 0)
		end
	end
	local slot, time = nextSlot(os.time())
	if slot then
		line("tnext", T(player, "tour.kind_" .. slot.kind), os.date("%d/%m %H:%M", time))
	end
	player:sendExtendedOpcode(TCG_DUEL_OPCODE, table.concat(out, "\n"))
end

local function refresh()
	dirty = false
	for id in pairs(viewers) do
		local player = Player(id)
		if player then
			sendTour(player)
		else
			viewers[id] = nil
		end
	end
end

-- a los que siguen (o a todos los apuntados), en su idioma
local function tellEntries(alive, ...)
	for _, entry in ipairs(tour.entries) do
		local player = (not alive or not entry.out) and online(entry)
		if player then tell(player, ...) end
	end
end

-- ===================== Mirar un duelo =====================
local function stopWatching(id)
	local duel = watching[id]
	if duel then
		duel.watchers[id] = nil
		watching[id] = nil
	end
end

local function watch(player, index)
	local match = tour and tour.round and tour.rounds[tour.round][index]
	if not match or not match.live then
		return warn(player, "tour.no_live")
	end
	if player:isInTcgDuel() then
		return
	end
	local id = player:getId()
	stopWatching(id)
	watching[id] = match.live
	match.live.watchers[id] = true
	tcgDuelShow(match.live, player)
end

-- ===================== Inscripcion =====================
local function open(kind, startsAt, test)
	tour = {kind = kind, state = "open", nextAt = startsAt, entries = {}, rounds = {}, test = test}
	dirty = true
	for _, player in ipairs(Game.getPlayers()) do
		tell(player, "tour.opened", T(player, "tour.kind_" .. kind), math.ceil((startsAt - os.time()) / 60))
	end
end

local function cancel(key)
	if not tour then return end
	for _, matches in ipairs(tour.rounds) do
		for _, match in ipairs(matches) do
			if match.live then tcgCloseTourDuel(match.live) end
		end
	end
	tellEntries(false, key or "tour.cancelled")
	tour = nil
	dirty = true
end

local function join(player)
	if not tour or tour.state ~= "open" then
		return warn(player, "tour.not_open")
	end
	if entryOf(player) then
		return
	end
	if not inHall(player) then
		return warn(player, "tour.go_hall")
	end
	if #tour.entries >= TCG_TOUR.max then
		return warn(player, "tour.full")
	end
	local id = player:getActiveTcgDeckId()
	if tcgLoanDecks[id] and not tcgTourKinds[tour.kind].loan then
		return warn(player, "tour.no_loan")
	end
	local problem = player:getTcgDeckProblem(id)
	if problem then
		return player:sendExtendedOpcode(TCG_DUEL_OPCODE, "tmsg|" .. clean(problem))
	end
	local cards = {}
	for _, n in ipairs(player:getTcgDeck(id).cards) do cards[#cards + 1] = n end
	tour.entries[#tour.entries + 1] = {guid = player:getGuid(), name = player:getName(), deck = cards, own = not tcgLoanDecks[id]}
	tell(player, "tour.joined")
	dirty = true
end

local function leave(player)
	local entry = entryOf(player)
	if not entry or tour.state ~= "open" then
		return
	end
	for index, other in ipairs(tour.entries) do
		if other == entry then table.remove(tour.entries, index) break end
	end
	tell(player, "tour.left")
	dirty = true
end

-- jugadores del servidor, para probar o completar (sin premios)
local function addBots(count)
	local used = {}
	for _, entry in ipairs(tour.entries) do used[entry.name] = true end
	for _, name in ipairs(BOT_NAMES) do
		if count < 1 or #tour.entries >= TCG_TOUR.max then break end
		if not used[name] and not Player(name) then
			tour.entries[#tour.entries + 1] = {name = name, bot = true, deck = tcgLoanDecks[math.random(101, 104)].cards}
			count = count - 1
		end
	end
	tour.test = true
	dirty = true
end

-- ===================== Rondas =====================
local function shuffle(list)
	for i = #list, 2, -1 do
		local j = math.random(i)
		list[i], list[j] = list[j], list[i]
	end
end

local function call()
	local matches = tour.rounds[tour.round]
	local final = #matches == 1
	local free = {}
	for i = 1, 8 do free[i] = i end
	for _, match in ipairs(matches) do
		if match.bye then
			match.winner = match.a
			local player = online(match.a)
			if player then tell(player, "tour.bye") end
		else
			match.table = final and 9 or table.remove(free, 1)
			for i, entry in ipairs({match.a, match.b}) do
				local player = online(entry)
				if player then
					local rival = i == 1 and match.b or match.a
					if final then
						tell(player, "tour.call_final", rival.name, TCG_TOUR.call)
					else
						tell(player, "tour.call", T(player, roundKey(#matches)), rival.name, match.table, TCG_TOUR.call)
					end
				end
			end
		end
	end
	tour.state, tour.nextAt = "call", os.time() + TCG_TOUR.call
	dirty = true
end

local function begin()
	if #tour.entries < TCG_TOUR.min then
		return cancel("tour.few")
	end
	shuffle(tour.entries)
	local size = 2
	while size < #tour.entries do size = size * 2 end
	local byes = size - #tour.entries
	-- los que pasan sin jugar se reparten por el cuadro
	local order = {}
	for i = 1, size / 2 do order[i] = i end
	shuffle(order)
	local first, pick = {}, 0
	for k, index in ipairs(order) do
		local match = {score = {0, 0}, bye = k <= byes}
		pick = pick + 1
		match.a = tour.entries[pick]
		if not match.bye then
			pick = pick + 1
			match.b = tour.entries[pick]
		end
		first[index] = match
	end
	tour.rounds, tour.round = {first}, 1
	-- las rondas siguientes se ven vacias en el cuadro
	while size > 2 do
		size = size / 2
		local matches = {}
		for i = 1, size / 2 do matches[i] = {score = {0, 0}} end
		tour.rounds[#tour.rounds + 1] = matches
	end
	call()
end

-- motivo por el que no puede jugar ahora (clave de texto), o nil
local function missing(entry)
	if entry.bot then
		return nil
	end
	local player = online(entry)
	if not player then
		return "tour.absent"
	elseif not inHall(player) then
		return "tour.absent"
	elseif player:isInTcgDuel() or player:isInTcgBet() then
		return "tour.busy"
	elseif entry.own and tcgDeckProblem(entry.deck, function(n) return player:getTcgCount(n) end) then
		return "tour.bad_deck"
	end
	return nil
end

local function decide(match, winner, score)
	match.winner, match.live = winner, nil
	match.score = score or match.score
	local loser = winner == match.a and match.b or match.a
	if loser then loser.out = true end
	dirty = true
end

local function launch()
	for _, match in ipairs(tour.rounds[tour.round]) do
		if not match.winner then
			local why = {missing(match.a), missing(match.b)}
			local bad = {missing(match.a) ~= nil, missing(match.b) ~= nil}
			if bad[1] or bad[2] then
				local w = bad[1] and bad[2] and math.random(2) or bad[1] and 2 or 1
				local sides = {match.a, match.b}
				for i = 1, 2 do
					local player = online(sides[i])
					if player then
						if i ~= w then
							tell(player, (i == 1 and missing(match.a) or missing(match.b)) or "tour.absent")
						else
							tell(player, "tour.walkover")
						end
					end
				end
				decide(match, sides[w])
			else
				local sides = {match.a, match.b}
				local players = {online(match.a), online(match.b)}
				for i = 1, 2 do
					local player = i == 1 and online(match.a) or i == 2 and online(match.b) or nil
					if player then
						stopWatching(player:getId())
						player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
						player:teleportTo(tables[match.table][i])
						player:setDirection(i == 1 and DIRECTION_EAST or DIRECTION_WEST)
						tables[match.table][i]:sendMagicEffect(CONST_ME_TELEPORT)
					end
				end
				match.live = tcgStartTourDuel(sides, {online(match.a) or false, online(match.b) or false},
					{match = match, title = roundKey(#tour.rounds[tour.round])}, TCG_TOUR.duel)
			end
		end
	end
	tour.state, tour.nextAt = "play", nil
	dirty = true
end

-- lo llama tcgduelnet.lua una sola vez, cuando el duelo ya tiene ganador
function tcgTourSettle(duel)
	local match = duel.tour.match
	for id in pairs(duel.watchers) do watching[id] = nil end
	if match.live ~= duel then
		return
	end
	local d = duel.d
	local sides = {match.a, match.b}
	decide(match, sides[d.over.winner], {TCG_PRIZES - #d.sides[1].prizes, TCG_PRIZES - #d.sides[2].prizes})
	local loser = online(sides[3 - d.over.winner])
	if loser and #tour.rounds[tour.round] > 1 then
		tell(loser, "tour.lost")
	end
end

local function finish()
	local final = tour.rounds[#tour.rounds][1]
	local second = final.winner == final.a and final.b or final.a
	final.winner.place, second.place = 1, 2
	local places = {{final.winner, 1}, {second, 2}}
	if #tour.entries >= 8 then
		for _, match in ipairs(tour.rounds[#tour.rounds - 1]) do
			places[#places + 1] = {match.winner == match.a and match.b or match.a, 3}
		end
	end
	for _, player in ipairs(Game.getPlayers()) do
		tell(player, "tour.champion", final.winner.name, T(player, "tour.kind_" .. tour.kind))
	end
	local champion = online(final.winner)
	if champion then
		champion:getPosition():sendMagicEffect(CONST_ME_FIREWORK_YELLOW)
	end
	if not tour.test then
		pay(tour.kind, #tour.entries, places, {final.winner.name, second.name})
	end
	tour.state, tour.nextAt = "done", os.time() + TCG_TOUR.podium
	dirty = true
end

local function endRound()
	local matches = tour.rounds[tour.round]
	if #matches == 1 then
		return finish()
	end
	local nextMatches = tour.rounds[tour.round + 1]
	for i, match in ipairs(nextMatches) do
		match.a, match.b = matches[i * 2 - 1].winner, matches[i * 2].winner
	end
	tour.round = tour.round + 1
	tour.state, tour.nextAt = "rest", os.time() + TCG_TOUR.rest
	tellEntries(true, "tour.rest", TCG_TOUR.rest)
	dirty = true
end

-- quien juega no se levanta de la silla
local function keepSeated()
	for _, match in ipairs(tour.rounds[tour.round]) do
		if match.live then
			for i = 1, 2 do
				local entry = i == 1 and match.a or match.b
				local player = online(entry)
				if player then
					local seat, p = tables[match.table][i], player:getPosition()
					if p.x ~= seat.x or p.y ~= seat.y or p.z ~= seat.z then
						player:teleportTo(seat)
						player:setDirection(i == 1 and DIRECTION_EAST or DIRECTION_WEST)
					end
				end
			end
		end
	end
end

local function checkSchedule(now)
	local slot, time = nextSlot(now)
	if slot and time - now <= TCG_TOUR.open and lastKey ~= time and ready() then
		lastKey = time
		open(slot.kind, time)
	end
end

-- el cuadro de la sala (objeto 47732, en 517,1431) ocupa 5x2 casillas: el clic en cualquiera de ellas
-- cae en el suelo, asi que ese suelo lleva la misma accion (actions.xml, actionid 47732)
local boardReady = false
local function prepareBoard()
	boardReady = true
	for x = 513, 517 do
		for y = 1430, 1431 do
			local tile = Tile(Position(x, y, 10))
			for _, item in ipairs(tile and tile:getItems() or {}) do
				item:setAttribute(ITEM_ATTRIBUTE_ACTIONID, 47732)
			end
			local ground = tile and tile:getGround()
			if ground then
				ground:setAttribute(ITEM_ATTRIBUTE_ACTIONID, 47732)
			end
		end
	end
end

-- globalevents/scripts/tcgtournament.lua, cada segundo
function tcgTourTick()
	if not TCG_ENABLED then
		return
	end
	if not boardReady then
		prepareBoard()
	end
	local now = os.time()
	if not tour then
		checkSchedule(now)
	elseif tour.state == "open" then
		local left = tour.nextAt - now
		if left <= 60 and not tour.warned then
			tour.warned = true
			tellEntries(false, "tour.soon")
		end
		if left <= 0 then begin() end
	elseif tour.state == "call" then
		if now >= tour.nextAt then launch() end
	elseif tour.state == "play" then
		keepSeated()
		local pending = false
		for _, match in ipairs(tour.rounds[tour.round]) do
			pending = pending or not match.winner
		end
		if not pending then endRound() end
	elseif tour.state == "rest" then
		if now >= tour.nextAt then call() end
	elseif tour.state == "done" and now >= tour.nextAt then
		tour = nil
		dirty = true
	end
	if dirty then refresh() end
end

-- ===================== Ordenes =====================
function tcgTourOpenWindow(player)
	viewers[player:getId()] = true
	sendTour(player)
end

function tcgTourCommand(player, param)
	local cmd, rest = param:match("^(%S+)%s*(.*)$")
	if cmd == "ver" then
		tcgTourOpenWindow(player)
	elseif cmd == "cerrar" then
		viewers[player:getId()] = nil
	elseif cmd == "apuntarse" then
		join(player)
	elseif cmd == "salir" then
		leave(player)
	elseif cmd == "mirar" then
		watch(player, tonumber(rest) or 0)
	elseif cmd == "dejar" then
		stopWatching(player:getId())
	end
	if dirty then refresh() end
end

-- talkactions/scripts/torneo.lua. Devuelve el texto para el administrador
function tcgTourAdmin(player, param)
	local cmd, rest = param:match("^(%S*)%s*(.*)$")
	if cmd == "abrir" then
		if tour then return "Ya hay un torneo en marcha." end
		local seconds, kind = rest:match("^(%d*)%s*(%a*)$")
		kind = tcgTourKinds[kind or ""] and kind or "daily"
		open(kind, os.time() + (tonumber(seconds) or 120))
	elseif not tour then
		return "No hay ningun torneo. Uso: /torneo abrir [segundos] [daily|weekly] | rivales N | empezar | cancelar"
	elseif cmd == "rivales" then
		if tour.state ~= "open" then return "Ya ha empezado." end
		addBots(tonumber(rest) or 1)
	elseif cmd == "empezar" then
		if tour.state ~= "open" then return "Ya ha empezado." end
		tour.nextAt = os.time()
	elseif cmd == "cancelar" then
		cancel()
		return "Torneo cancelado."
	end
	if dirty then refresh() end
	return string.format("Torneo %s, %s, %d jugadores%s.", tour.kind, tour.state, #tour.entries, tour.test and " (sin premios)" or "")
end

-- creaturescripts/scripts/logout.lua (via tcgDuelOnLogout)
function tcgTourOnLogout(player)
	viewers[player:getId()] = nil
	stopWatching(player:getId())
end
