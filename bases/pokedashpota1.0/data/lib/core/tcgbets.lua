-- Apuestas de los duelos amistosos: cartas, dinero (banco) y Pokemon.
-- La misma mesa sirve para el intercambio directo (bet.trade): al validar los dos no hay duelo, lo de cada uno pasa al otro.
--
-- 1. Al aceptar un reto se abre la mesa de apuestas. Cada uno pone lo suyo y los dos validan. Cualquier cambio borra
--    las dos validaciones, y al validar se manda el numero de version que se esta viendo: no vale para otra apuesta.
--    Tras un cambio del rival no se puede validar durante unos segundos.
-- 2. Con las dos validaciones, lo apostado sale de los jugadores y queda retenido en `pkd_tcg_stakes`.
-- 3. Al acabar, todo pasa al ganador (o vuelve a cada uno si el duelo no llego al primer turno).
--
-- Para que una caida del servidor no duplique ni pierda nada:
--   * Las filas se escriben antes de quitar las cosas, y al quitarlas el jugador se guarda con la marca BET_HELD = numero de
--     apuesta. Si el servidor cae antes de guardarlo, su inventario conserva las cosas y la marca es menor: esa fila se borra.
--   * El reparto es una sola orden SQL (columna `dest`). Entregar es dar las cosas, poner BET_PAID, guardar y borrar las filas:
--     si cae a mitad, al entrar se mira la marca y se entrega solo si no llego a guardarse.
--   * `dest` = 0 es "en juego". Tras un reinicio, lo que siga en juego vuelve a su dueno.
--
-- Ordenes (talkaction "tcgduelo apuesta ..."):
--   poke <n> | quitar <n> | carta <carta> <copias> | dinero <cantidad> | validar <version> | cancelar | lista | cartas

local unpack = unpack or table.unpack

TCG_BET_HELD_STORAGE = 96996   -- ultima apuesta con la que se guardo al jugador sin lo apostado
TCG_BET_PAID_STORAGE = 96997   -- ultima apuesta que se le entrego
TCG_BET_SECONDS = 180          -- tiempo para ponerse de acuerdo
TCG_BET_REVIEW_SECONDS = 3     -- si el rival cambia algo, hay que esperar esto para validar (contra el timo del ultimo segundo)
TCG_BET_MAX_POKEMON = 6
TCG_BET_MAX_CARDS = 8          -- cartas distintas

local tables = {}   -- [id del jugador] = mesa de apuestas abierta
local snapshots = {} -- [id del jugador] = Pokemon que se le han ensenado para elegir

local function clean(value)
	return (tostring(value or ""):gsub("[|\n\r]", " "))
end

local function tell(player, ...)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, ...))
end

local function send(player, text)
	player:sendExtendedOpcode(TCG_DUEL_OPCODE, text)
end

-- ===================== Base de datos =====================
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

-- crea las tablas y, la primera vez tras arrancar, devuelve lo que se quedo en juego
-- (la variable es global para que un /reload no lo repita con duelos en marcha)
local function ready()
	if tcgBetsReady then
		return true
	end
	pokeMarketEnsureTables() -- lo que no cabe en el cinturon va a "Recibidos"
	local ok = db.query([[CREATE TABLE IF NOT EXISTS `pkd_tcg_bets` (
		`id` INT NOT NULL AUTO_INCREMENT, `player1` INT NOT NULL, `player2` INT NOT NULL,
		`name1` VARCHAR(255) NOT NULL, `name2` VARCHAR(255) NOT NULL, `summary` TEXT NOT NULL,
		`winner` INT NOT NULL DEFAULT 0, `state` VARCHAR(16) NOT NULL, `created` INT NOT NULL, `ended` INT NOT NULL DEFAULT 0,
		PRIMARY KEY (`id`)
	) ENGINE=InnoDB DEFAULT CHARSET=utf8]])
	ok = ok and db.query([[CREATE TABLE IF NOT EXISTS `pkd_tcg_stakes` (
		`id` INT NOT NULL AUTO_INCREMENT, `bet_id` INT NOT NULL, `owner` INT NOT NULL, `dest` INT NOT NULL DEFAULT 0,
		`kind` VARCHAR(8) NOT NULL, `itemid` INT NOT NULL, `count` BIGINT NOT NULL, `special` TEXT NOT NULL, `name` VARCHAR(255) NOT NULL,
		PRIMARY KEY (`id`), KEY `bet_id` (`bet_id`), KEY `dest` (`dest`)
	) ENGINE=InnoDB DEFAULT CHARSET=utf8]])
	-- lo que nunca llego a salir del inventario guardado de su dueno, no cuenta
	ok = ok and db.query("DELETE `s` FROM `pkd_tcg_stakes` `s` LEFT JOIN `player_storage` `p` ON `p`.`player_id` = `s`.`owner` AND `p`.`key` = " ..
		TCG_BET_HELD_STORAGE .. " WHERE `s`.`dest` = 0 AND (`p`.`value` IS NULL OR `p`.`value` < `s`.`bet_id`)")
	ok = ok and db.query("UPDATE `pkd_tcg_stakes` SET `dest` = `owner` WHERE `dest` = 0")
	ok = ok and db.query("UPDATE `pkd_tcg_bets` SET `state` = 'restart', `ended` = " .. os.time() .. " WHERE `state` = 'playing'")
	tcgBetsReady = ok and true or false
	return tcgBetsReady
end

-- guarda al jugador ahora mismo. Si tiene un Pokemon fuera, se guarda como recogido: si no, tras una caida
-- la Ball se quedaria marcada como en uso
function tcgSaveNow(player)
	local ball = player:getUsingBall()
	local ballId = ball and ball:getId()
	local key = ballId and getBallKey(ballId)
	local info = key and balls[key]
	if ball then
		if info and ballId == info.usedOff then ball:transform(info.usedOn) end
		ball:setSpecialAttribute("isBeingUsed", 0)
	end
	local ok = player:save()
	if ball then
		if info and ballId == info.usedOff then ball:transform(ballId) end
		ball:setSpecialAttribute("isBeingUsed", 1)
	end
	return ok
end

-- ===================== Entregar =====================
-- a "Recibidos" del mercado, todo o nada
local function toLocker(player, stake)
	if not db.query("START TRANSACTION") then
		return false
	end
	if db.query("INSERT INTO `pkd_market_locker` (`player_id`, `itemid`, `count`, `special`, `name`, `reason`, `created`) SELECT `dest`, `itemid`, 1, `special`, `name`, " ..
		db.escapeString("~bet~") .. ", " .. os.time() .. " FROM `pkd_tcg_stakes` WHERE `id` = " .. stake.id)
		and db.query("DELETE FROM `pkd_tcg_stakes` WHERE `id` = " .. stake.id) then
		return db.query("COMMIT")
	end
	db.query("ROLLBACK")
	return false
end

local function addBall(player, stake)
	local belt = player:getPokemonBelt()
	if not belt or belt:getEmptySlots() < 1 then
		return false
	end
	local item = belt:addItem(stake.itemid, 1)
	if not item then
		return false
	end
	item:setAttribute(ITEM_ATTRIBUTE_SPECIAL, stake.special)
	return true
end

local saveNow = tcgSaveNow

-- da al jugador todo lo que tiene pendiente. Devuelve cuantas cosas y cuantos Pokemon han ido a "Recibidos"
function tcgBetDeliver(player)
	if not ready() then
		return 0, 0
	end
	local guid = player:getGuid()
	local stakes = readAll("SELECT `id`, `bet_id`, `kind`, `itemid`, `count`, `special`, `name` FROM `pkd_tcg_stakes` WHERE `dest` = " .. guid ..
		" ORDER BY `bet_id`, `id`", {"id", "bet_id", "itemid", "count"}, {"kind", "special", "name"})
	local bets, order = {}, {}
	for _, stake in ipairs(stakes) do
		if not bets[stake.bet_id] then
			bets[stake.bet_id] = {}
			order[#order + 1] = stake.bet_id
		end
		table.insert(bets[stake.bet_id], stake)
	end
	local given, stored = 0, 0
	for _, betId in ipairs(order) do
		local done = true
		if player:getStorageValue(TCG_BET_PAID_STORAGE) < betId then
			-- primero lo que va a la base de datos, que no depende de guardar al jugador
			local belt = player:getPokemonBelt()
			local free = belt and belt:getEmptySlots() or 0
			local rest = {}
			for _, stake in ipairs(bets[betId]) do
				if stake.kind == "poke" and free < 1 then
					if toLocker(player, stake) then
						given, stored = given + 1, stored + 1
					else
						done = false
					end
				else
					if stake.kind == "poke" then free = free - 1 end
					rest[#rest + 1] = stake
				end
			end
			-- si algo no se ha podido mandar, no se toca nada mas de esta apuesta: se reintenta al entrar
			if done then
				for _, stake in ipairs(rest) do
					if stake.kind == "card" then
						player:setTcgCount(stake.itemid, player:getTcgCount(stake.itemid) + stake.count)
					elseif stake.kind == "money" then
						player:addMoney(stake.count)
					elseif not addBall(player, stake) then
						if toLocker(player, stake) then
							stored = stored + 1
						else
							print("WARNING! Apuesta " .. betId .. ": no se ha podido entregar " .. stake.name .. " a " .. player:getName() .. " (fila " .. stake.id .. ").")
							-- pasa a una apuesta nueva (numero mayor) para que se vuelva a intentar al entrar
							db.query("INSERT INTO `pkd_tcg_bets` (`player1`, `player2`, `name1`, `name2`, `summary`, `state`, `created`) VALUES (" .. guid .. ", 0, " ..
								db.escapeString(player:getName()) .. ", '', 'pendiente', 'late', " .. os.time() .. ")")
							db.query("UPDATE `pkd_tcg_stakes` SET `bet_id` = (SELECT MAX(`id`) FROM `pkd_tcg_bets`) WHERE `id` = " .. stake.id)
						end
					end
					given = given + 1
				end
				player:setStorageValue(TCG_BET_PAID_STORAGE, betId)
				done = saveNow(player)
			end
		end
		-- si no se ha podido guardar, las filas se quedan: la marca BET_PAID evita entregarlo dos veces
		if done then
			db.query("DELETE FROM `pkd_tcg_stakes` WHERE `dest` = " .. guid .. " AND `bet_id` = " .. betId)
		end
	end
	if given > 0 then
		pcall(player.refreshPokemonBar, player, {}, {})
	end
	return given, stored
end

-- creaturescripts/scripts/login.lua
function tcgBetOnLogin(player)
	local given, stored = tcgBetDeliver(player)
	if given > 0 then
		tell(player, "tcgbet.delivered", given)
		if stored > 0 then
			tell(player, "tcgbet.stored", stored)
		end
	end
end

-- ===================== Que se puede apostar =====================
-- copias libres: ni ligadas al jugador (tcgcards.lua) ni necesarias para ninguna de sus barajas
function tcgFreeCopies(player, n)
	local used = 0
	for id = 1, TCG_DECK_MAX do
		local deck = player:getTcgDeck(id)
		if deck then
			local copies = 0
			for _, other in ipairs(deck.cards) do
				if other == n then copies = copies + 1 end
			end
			used = math.max(used, copies)
		end
	end
	return math.max(0, player:getTcgCount(n) - math.max(used, player:getTcgBound(n)))
end

local freeCopies = tcgFreeCopies

local function sameBall(a, b)
	return a.itemid == b.itemid and a.special == b.special
end

local function pokemonOf(player)
	local list = {}
	for _, item in ipairs(pokeMarketSellable(player)) do
		if item.category == "pokemon" then list[#list + 1] = item end
	end
	return list
end

local function isEmpty(offer)
	return offer.money == 0 and #offer.pokes == 0 and #offer.cards == 0
end

-- motivo (clave de texto y datos) por el que ya no puede pagar lo que ofrece, o nil
local function offerProblem(player, offer)
	if offer.money > player:getBankBalance() then
		return "tcgbet.no_money"
	end
	for _, card in ipairs(offer.cards) do
		if card.count > freeCopies(player, card.n) then
			return "tcgbet.no_card", tcgCards[card.n].name
		end
	end
	local have = #offer.pokes > 0 and pokemonOf(player) or {}
	for _, poke in ipairs(offer.pokes) do
		local index
		for i, item in ipairs(have) do
			if sameBall(item, poke) then index = i break end
		end
		if not index then
			return "tcgbet.no_poke", poke.name
		end
		table.remove(have, index) -- dos iguales necesitan dos Balls
	end
	return nil
end

-- ===================== Mesa de apuestas =====================
local function sideOf(bet, player)
	return bet.players[1] == player:getId() and 1 or 2
end

local function pokeLine(player, poke)
	return table.concat({clean(poke.name), clean(poke.icon), clean(pokeMarketInfo(player, poke.itemid, poke.special))}, "|")
end

local function sendBet(bet)
	for me = 1, 2 do
		local player = Player(bet.players[me])
		if player then
			local out = {table.concat({"bet", clean(bet.names[3 - me]), bet.version, bet.ok[me] and 1 or 0, bet.ok[3 - me] and 1 or 0,
				math.max(0, bet.expires - os.time()), player:getBankBalance(), math.max(0, bet.review[me] - os.time()), bet.trade and 1 or 0}, "|")}
			for rel = 1, 2 do
				local offer = bet.offers[rel == 1 and me or 3 - me]
				out[#out + 1] = "bmoney|" .. rel .. "|" .. offer.money
				for index, poke in ipairs(offer.pokes) do
					out[#out + 1] = "bpoke|" .. rel .. "|" .. index .. "|" .. pokeLine(player, poke)
				end
				for _, card in ipairs(offer.cards) do
					out[#out + 1] = "bcard|" .. rel .. "|" .. card.n .. "|" .. card.count
				end
			end
			send(player, table.concat(out, "\n"))
		end
	end
end

-- los avisos hablan del duelo o del intercambio
local function reasonFor(bet, reason)
	return bet.trade and reason:gsub("^tcgbet%.", "tcgtrade.") or reason
end

-- reason: clave de texto para los dos (nil si no hace falta avisar)
local function closeBet(bet, reason, ...)
	bet.closed = true
	for i = 1, 2 do
		local id = bet.players[i]
		if tables[id] == bet then tables[id] = nil end
		snapshots[id] = nil
		local player = Player(id)
		if player then
			send(player, "betend")
			if reason then tell(player, (reasonFor(bet, reason)), ...) end
		end
	end
end

-- me: quien ha cambiado su apuesta; el otro tiene que revisarla
local function changed(bet, me)
	bet.version = bet.version + 1
	bet.review[3 - me] = os.time() + TCG_BET_REVIEW_SECONDS
	bet.ok = {false, false}
	sendBet(bet)
end

function Player.isInTcgBet(self)
	return tables[self:getId()] ~= nil
end

local function tick(bet)
	if bet.closed then
		return
	end
	if not Player(bet.players[1]) or not Player(bet.players[2]) then
		return closeBet(bet, "tcgbet.left")
	end
	if os.time() >= bet.expires then
		return closeBet(bet, "tcgbet.expired")
	end
	addEvent(tick, 1000, bet)
end

-- algo suyo sigue retenido o sin entregar (solo si la base de datos ha fallado). Las marcas van en orden de apuesta:
-- no se puede empezar otra hasta cerrar la anterior
local function hasPending(player)
	local guid = player:getGuid()
	return #readAll("SELECT `s`.`id` AS `id` FROM `pkd_tcg_stakes` `s` JOIN `pkd_tcg_bets` `b` ON `b`.`id` = `s`.`bet_id` WHERE `s`.`dest` = " .. guid ..
		" OR (`s`.`dest` = 0 AND (`b`.`player1` = " .. guid .. " OR `b`.`player2` = " .. guid .. ")) LIMIT 1", {"id"}) > 0
end

function tcgBetOpen(player1, player2, trade)
	if not ready() then
		if trade then
			tell(player1, "tcgtrade.failed")
			return tell(player2, "tcgtrade.failed")
		end
		-- sin base de datos no se apuesta, pero se puede jugar
		return tcgStartDuel(player1, player2)
	end
	-- por si quedara algo por entregar de antes
	tcgBetDeliver(player1)
	tcgBetDeliver(player2)
	if hasPending(player1) or hasPending(player2) then
		tell(player1, "tcgbet.pending")
		return tell(player2, "tcgbet.pending")
	end
	local bet = {
		trade = trade,
		players = {player1:getId(), player2:getId()},
		names = {player1:getName(), player2:getName()},
		offers = {{money = 0, pokes = {}, cards = {}}, {money = 0, pokes = {}, cards = {}}},
		ok = {false, false}, version = 1, review = {0, 0}, expires = os.time() + TCG_BET_SECONDS,
	}
	tables[player1:getId()], tables[player2:getId()] = bet, bet
	sendBet(bet)
	addEvent(tick, 1000, bet)
end

-- ===================== Retener y empezar =====================
local function removeStake(player, kind, stake)
	if kind == "money" then
		return player:removeMoney(stake)
	elseif kind == "card" then
		local count = player:getTcgCount(stake.n)
		if count < stake.count then return false end
		player:setTcgCount(stake.n, count - stake.count)
		return true
	end
	local item = pokeMarketFind(player, stake.itemid, stake.special, 1)
	return item ~= nil and item:getSpecialAttribute("pokeStarter") ~= 1 and item:remove(1)
end

local function summary(bet)
	local parts = {}
	for i = 1, 2 do
		local offer, list = bet.offers[i], {}
		if offer.money > 0 then list[#list + 1] = "$" .. offer.money end
		for _, poke in ipairs(offer.pokes) do list[#list + 1] = poke.name end
		for _, card in ipairs(offer.cards) do list[#list + 1] = card.count .. "x carta " .. card.n end
		parts[i] = bet.names[i] .. ": " .. (#list > 0 and table.concat(list, ", ") or "-")
	end
	return table.concat(parts, " / ")
end

-- devuelve el numero de apuesta, o nil si algo ha fallado (y entonces nadie pierde nada)
local function hold(bet, players)
	local guid = {players[1]:getGuid(), players[2]:getGuid()}
	if not db.query("INSERT INTO `pkd_tcg_bets` (`player1`, `player2`, `name1`, `name2`, `summary`, `state`, `created`) VALUES (" ..
		guid[1] .. ", " .. guid[2] .. ", " .. db.escapeString(bet.names[1]) .. ", " .. db.escapeString(bet.names[2]) .. ", " ..
		db.escapeString(summary(bet)) .. ", 'playing', " .. os.time() .. ")") then
		return nil
	end
	local row = readAll("SELECT MAX(`id`) AS `id` FROM `pkd_tcg_bets` WHERE `player1` = " .. guid[1] .. " AND `player2` = " .. guid[2], {"id"})[1]
	local betId = row and row.id
	if not betId or betId < 1 then
		return nil
	end

	local stakes = {}
	for i = 1, 2 do
		local offer = bet.offers[i]
		if offer.money > 0 then stakes[#stakes + 1] = {i, "money", offer.money, 0, offer.money, "", "$"} end
		for _, card in ipairs(offer.cards) do stakes[#stakes + 1] = {i, "card", card, card.n, card.count, "", tcgCards[card.n].name} end
		for _, poke in ipairs(offer.pokes) do stakes[#stakes + 1] = {i, "poke", poke, poke.itemid, 1, poke.special, poke.name} end
	end
	local function undo()
		db.query("DELETE FROM `pkd_tcg_stakes` WHERE `bet_id` = " .. betId)
		db.query("UPDATE `pkd_tcg_bets` SET `state` = 'failed', `ended` = " .. os.time() .. " WHERE `id` = " .. betId)
	end
	for _, s in ipairs(stakes) do
		if not db.query("INSERT INTO `pkd_tcg_stakes` (`bet_id`, `owner`, `kind`, `itemid`, `count`, `special`, `name`) VALUES (" .. betId .. ", " .. guid[s[1]] .. ", " ..
			db.escapeString(s[2]) .. ", " .. s[4] .. ", " .. s[5] .. ", " .. db.escapeString(s[6]) .. ", " .. db.escapeString(s[7]) .. ")") then
			undo()
			return nil
		end
	end

	-- a partir de aqui no puede fallar (se ha comprobado antes); si aun asi falla, lo quitado se devuelve
	for index, s in ipairs(stakes) do
		if not removeStake(players[s[1]], s[2], s[3]) then
			undo()
			for back = 1, index - 1 do
				local b = stakes[back]
				local owner = players[b[1]]
				if b[2] == "money" then
					owner:addMoney(b[5])
				elseif b[2] == "card" then
					owner:setTcgCount(b[4], owner:getTcgCount(b[4]) + b[5])
				else
					local item = owner:addItem(b[4], 1, true)
					if item then item:setAttribute(ITEM_ATTRIBUTE_SPECIAL, b[6]) end
				end
			end
			return nil
		end
	end
	local saved = true
	for i = 1, 2 do
		players[i]:setStorageValue(TCG_BET_HELD_STORAGE, betId)
	end
	for i = 1, 2 do
		if #bet.offers[i].pokes > 0 then pcall(players[i].refreshPokemonBar, players[i], {}, {}) end
		saved = saveNow(players[i]) and saved
	end
	if not saved then
		db.query("UPDATE `pkd_tcg_stakes` SET `dest` = `owner` WHERE `bet_id` = " .. betId)
		db.query("UPDATE `pkd_tcg_bets` SET `state` = 'failed', `ended` = " .. os.time() .. " WHERE `id` = " .. betId)
		tcgBetDeliver(players[1])
		tcgBetDeliver(players[2])
		return nil
	end
	return betId
end

-- intercambio: una sola orden cruza lo retenido; despues se entrega (o al entrar, si el servidor cae aqui)
local function swap(betId, ids, guids, try)
	if not db.query("UPDATE `pkd_tcg_stakes` SET `dest` = IF(`owner` = " .. guids[1] .. ", " .. guids[2] .. ", " .. guids[1] .. ") WHERE `bet_id` = " .. betId .. " AND `dest` = 0") then
		if (try or 1) < 60 then addEvent(swap, 10000, betId, ids, guids, (try or 1) + 1) end
		return
	end
	db.query("UPDATE `pkd_tcg_bets` SET `state` = 'trade', `ended` = " .. os.time() .. " WHERE `id` = " .. betId)
	for i = 1, 2 do
		local player = Player(ids[i])
		if player and player:getGuid() == guids[i] then
			local _, stored = tcgBetDeliver(player)
			tell(player, "tcgtrade.done")
			if stored > 0 then tell(player, "tcgbet.stored", stored) end
		end
	end
end

local function begin(bet)
	local players = {Player(bet.players[1]), Player(bet.players[2])}
	if not players[1] or not players[2] then
		return closeBet(bet, "tcgbet.left")
	end
	for i = 1, 2 do
		-- lo que ha cambiado de manos desde que se puso (vendido, soltado...) se quita de la oferta
		local problem, data = offerProblem(players[i], bet.offers[i])
		if problem then
			bet.offers[i] = {money = 0, pokes = {}, cards = {}}
			tell(players[i], problem, data)
			return changed(bet, i)
		end
		local deckProblem = not bet.trade and players[i]:getTcgDeckProblem(players[i]:getActiveTcgDeckId())
		if deckProblem then
			players[i]:sendTextMessage(MESSAGE_EVENT_ADVANCE, deckProblem)
			return closeBet(bet, "tcgbet.failed")
		end
	end
	if isEmpty(bet.offers[1]) and isEmpty(bet.offers[2]) then
		closeBet(bet)
		return tcgStartDuel(players[1], players[2])
	end
	local betId = hold(bet, players)
	if not betId then
		return closeBet(bet, "tcgbet.failed")
	end
	closeBet(bet)
	if bet.trade then
		return swap(betId, bet.players, {players[1]:getGuid(), players[2]:getGuid()})
	end
	tcgStartDuel(players[1], players[2], {
		id = betId, offers = bet.offers, guids = {players[1]:getGuid(), players[2]:getGuid()},
	})
end

-- ===================== Final del duelo =====================
-- lo llama tcgduelnet.lua una sola vez, cuando el duelo ya tiene ganador
function tcgBetSettle(duel, try)
	local bet = duel.bet
	-- si no llego a empezar el primer turno, cada uno recupera lo suyo
	bet.refund = duel.d.turnNo == 0
	local winner = duel.d.over.winner
	local dest = bet.refund and "`owner`" or bet.guids[winner]
	if not db.query("UPDATE `pkd_tcg_stakes` SET `dest` = " .. dest .. " WHERE `bet_id` = " .. bet.id .. " AND `dest` = 0") then
		-- base de datos caida: lo apostado sigue retenido; se reintenta
		if (try or 1) < 60 then addEvent(tcgBetSettle, 10000, duel, (try or 1) + 1) end
		return
	end
	db.query("UPDATE `pkd_tcg_bets` SET `winner` = " .. (bet.refund and 0 or bet.guids[winner]) .. ", `state` = '" .. (bet.refund and "refund" or "done") ..
		"', `ended` = " .. os.time() .. " WHERE `id` = " .. bet.id)
	for i = 1, 2 do
		local player = duel.players[i] and Player(duel.players[i])
		if player and (bet.refund or i == winner) then
			local _, stored = tcgBetDeliver(player)
			if stored > 0 then
				tell(player, "tcgbet.stored", stored)
			end
		end
	end
end

-- lineas del resultado: stake|win/back/lose|tipo|nombre o carta|cantidad|icono|ficha
function tcgBetLines(duel, player, me)
	local bet, out = duel.bet, {}
	local function add(kind, offer)
		if offer.money > 0 then out[#out + 1] = "stake|" .. kind .. "|money||" .. offer.money end
		for _, poke in ipairs(offer.pokes) do out[#out + 1] = "stake|" .. kind .. "|poke|" .. clean(poke.name) .. "|1|" .. clean(poke.icon) end
		for _, card in ipairs(offer.cards) do out[#out + 1] = "stake|" .. kind .. "|card|" .. card.n .. "|" .. card.count end
	end
	if bet.refund then
		add("back", bet.offers[me])
	elseif duel.d.over.winner == me then
		add("win", bet.offers[3 - me])
		add("back", bet.offers[me])
	else
		add("lose", bet.offers[me])
	end
	return out
end

-- ===================== Ordenes del cliente =====================
local function sendList(player)
	local list = pokemonOf(player)
	snapshots[player:getId()] = list
	-- en trozos: cada mensaje tiene un tamano maximo
	local out, size = {"bpicks|1"}, 0
	for index, poke in ipairs(list) do
		local line = "bpick|" .. index .. "|" .. pokeLine(player, poke)
		if size + #line > 7000 then
			send(player, table.concat(out, "\n"))
			out, size = {"bpicks|0"}, 0
		end
		out[#out + 1] = line
		size = size + #line + 1
	end
	send(player, table.concat(out, "\n"))
end

local function sendCards(player)
	local parts = {}
	for n in pairs(tcgCards) do
		if player:getTcgCount(n) > 0 then
			local free = freeCopies(player, n)
			if free > 0 then parts[#parts + 1] = n .. ":" .. free end
		end
	end
	send(player, "bfree|" .. table.concat(parts, ","))
end

function tcgBetCommand(player, param)
	local bet = tables[player:getId()]
	if not bet then
		return send(player, "betend")
	end
	local cmd, rest = param:match("^(%S+)%s*(.*)$")
	local a, b = (rest or ""):match("^(%d+)%s*(%d*)$")
	a, b = tonumber(a), tonumber(b)
	local me = sideOf(bet, player)
	local offer = bet.offers[me]
	if cmd == "cancelar" then
		return closeBet(bet, "tcgbet.cancelled", player:getName())
	elseif cmd == "lista" then
		return sendList(player)
	elseif cmd == "cartas" then
		return sendCards(player)
	elseif cmd == "validar" and a then
		-- solo vale para la version que tiene delante
		if a ~= bet.version or bet.review[me] > os.time() then
			return sendBet(bet)
		end
		local problem, data = offerProblem(player, offer)
		if problem then
			tell(player, problem, data)
			bet.offers[me] = {money = 0, pokes = {}, cards = {}}
			return changed(bet, me)
		end
		if bet.trade and isEmpty(bet.offers[1]) and isEmpty(bet.offers[2]) then
			return tell(player, "tcgtrade.empty")
		end
		bet.ok[me] = not bet.ok[me]
		if bet.ok[1] and bet.ok[2] then
			return begin(bet)
		end
		return sendBet(bet)
	elseif cmd == "dinero" and a then
		if a > player:getBankBalance() then
			return tell(player, "tcgbet.no_money")
		end
		if a > pokeMarket.maxPrice or a == offer.money then return end
		offer.money = a
	elseif cmd == "poke" and a then
		local poke = snapshots[player:getId()] and snapshots[player:getId()][a]
		if not poke then return end
		if #offer.pokes >= TCG_BET_MAX_POKEMON then
			return tell(player, "tcgbet.max_poke", TCG_BET_MAX_POKEMON)
		end
		offer.pokes[#offer.pokes + 1] = poke
		local problem, data = offerProblem(player, offer)
		if problem then
			table.remove(offer.pokes)
			return tell(player, problem, data)
		end
	elseif cmd == "quitar" and a and offer.pokes[a] then
		table.remove(offer.pokes, a)
	elseif cmd == "carta" and a and b and tcgCards[a] then
		local index
		for i, card in ipairs(offer.cards) do
			if card.n == a then index = i end
		end
		if b > 0 and b > freeCopies(player, a) then
			return tell(player, "tcgbet.no_card", tcgCards[a].name)
		end
		if b == 0 then
			if not index then return end
			table.remove(offer.cards, index)
		elseif index then
			offer.cards[index].count = b
		elseif #offer.cards >= TCG_BET_MAX_CARDS then
			return tell(player, "tcgbet.max_cards", TCG_BET_MAX_CARDS)
		else
			offer.cards[#offer.cards + 1] = {n = a, count = b}
		end
	else
		return
	end
	changed(bet, me)
end

-- creaturescripts/scripts/logout.lua (via tcgDuelOnLogout)
function tcgBetOnLogout(player)
	local bet = tables[player:getId()]
	if bet then
		closeBet(bet, "tcgbet.left")
	end
end
