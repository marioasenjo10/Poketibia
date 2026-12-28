-- Duelos de cartas TCG entre jugadores (y contra el rival de practica): retos, reloj y mensajes al cliente.
-- Las reglas estan en tcgduel.lua y tcgeffects.lua; las barajas en tcgdecks.lua. Cliente: modules/game_tcgduel (opcode 98).
-- Ordenes ocultas (talkaction "tcgduelo"):
--   practicar | retar <nombre> | cambio <nombre> (intercambio) | aceptar <nombre> | rechazar <nombre> | rendirse
--   apuesta ... (mesa de apuestas: tcgbets.lua) | clasificatoria ... (tcgranked.lua) | torneo ... (tcgtournament.lua)
--   mano <posicion> <carta> | atacar <casilla> <ataque> | habilidad <casilla> | retirar | estadio | fin | elegir <opcion>
-- La posicion de un Pokemon es 1 = activo, 2 a 6 = banca.

local unpack = unpack or table.unpack

TCG_DUEL_OPCODE = 98
TCG_TURN_SECONDS = 60
TCG_ASK_SECONDS = 30       -- para responder en el turno del otro (elegir nuevo activo...)
TCG_MAX_STRIKES = 2        -- turnos seguidos sin hacer nada antes de perder
TCG_INVITE_SECONDS = 30

local duels = {}           -- [id del jugador] = duelo
local invites = {}         -- [id del retado] = {from = id, expires = os.time()}
local lastInvite = {}      -- [id del que reta] = os.time()

local function text(player, prefix, key, ...)
	local full = prefix .. key
	return T(player, full, ...)
end

local function clean(value)
	return (tostring(value or ""):gsub("[|\n\r;~]", " "))
end

function Player.isInTcgDuel(self)
	return duels[self:getId()] ~= nil
end

local function sideIn(duel, playerId)
	return duel.players[1] == playerId and 1 or duel.players[2] == playerId and 2 or nil
end

-- ===================== Lo que ve cada jugador =====================
local function condText(mon)
	local list = {}
	for _, cond in ipairs({"psn", "brn", "slp", "par", "cnf"}) do
		if mon.cond[cond] then list[#list + 1] = cond end
	end
	return table.concat(list, ",")
end

-- watch: lo ve alguien del publico, desde el lado 1. No se manda ninguna mano, ni jugadas, ni preguntas
local function buildView(duel, player, me, watch)
	local d = duel.d
	local out = {}
	local function line(...)
		local parts = {...}
		for i = 1, #parts do parts[i] = clean(parts[i]) end
		out[#out + 1] = table.concat(parts, "|")
	end
	local waiting = d:waiting()
	local myAsk = not watch and d.asks[me] or nil
	line("state", duel.id, d.turn == me and 1 or 0, not watch and (myAsk or (waiting == me)) and 1 or 0, math.max(0, (duel.deadline or 0) - os.time()), d.turnNo, d.stadium or 0)
	for rel = 1, 2 do
		local i = rel == 1 and me or 3 - me
		local side = d.sides[i]
		line("side", rel, side.name, #side.deck, #side.discard, side.discard[#side.discard] or 0, #side.prizes, #side.hand)
		if d.turnNo > 0 then
			for slot, mon in ipairs(d:mons(i)) do
				line("mon", rel, side.active and slot or slot + 1, mon.n, mon:left(), mon:hp(), mon.energy, condText(mon), mon.tool or 0)
			end
		elseif rel == 1 and side.active and not watch then
			line("mon", 1, 1, side.active.n, side.active:left(), side.active:hp(), 0, "", 0)
		end
	end
	if duel.tour then
		line("title", text(player, "", duel.tour.title))
	end
	if watch then
		line("watch", d.over and d.over.winner or 0)
	end
	local can = not watch and d:canAct(me)
	local hand = {}
	for _, n in ipairs(watch and {} or d.sides[me].hand) do
		local ok, why = false, "notyourturn"
		if can then ok, why = d:canPlay(me, n) end
		hand[#hand + 1] = table.concat({n, ok and 1 or 0, ok and "" or clean(text(player, "tcgno.", why))}, "~")
	end
	out[#out + 1] = "hand|" .. table.concat(hand, ";")
	if d.turnNo > 0 and not d.over and not watch then
		local function act(id, kind, n, index, ok, why, extra)
			line("act", id, kind, n, index, (can and ok) and 1 or 0, (can and not ok and why) and text(player, "tcgno.", why) or "", extra or "")
		end
		for slot, mon in ipairs(d:mons(me)) do
			for index, attack in ipairs(mon:card().attacks or {}) do
				local ok, why = d:canAttack(me, mon, attack)
				if mon == d.sides[me].active or why ~= "bench" then
					act("atacar " .. slot .. " " .. index, "attack", mon.n, index, ok, why, d:attackCost(me, mon, attack))
				end
			end
			if tcgAbilities[mon:base()] then
				act("habilidad " .. slot, "ability", mon.n, 1, d:canAbility(me, mon), "notarget")
			end
		end
		if d.sides[me].active then
			local ok, why = d:canRetreat(me)
			act("retirar", "retreat", d.sides[me].active.n, 0, ok, why, d:retreatCost(me))
		end
		if d.stadium and tcgBase(d.stadium) == 157 then
			act("estadio", "stadium", d.stadium, 0, d:canStadium(me), "notarget")
		end
	end
	if myAsk then
		line("ask", text(player, "tcgask.", myAsk.key), myAsk.pass and 1 or 0)
		for index, option in ipairs(myAsk.options) do
			line("opt", index, option.card, option.text or "", option.side and (option.side == me and 1 or 2) or 0)
		end
	end
	for _, hit in ipairs(d.hits) do
		line("hit", hit.side == me and 1 or 2, hit.slot, hit.amount, hit.kind, hit.card, hit.by)
	end
	for _, show in ipairs(d.shows) do
		-- el premio que coge el otro no se dice cual es (ni al publico)
		local secret = show.kind == "prize" and (watch or show.side ~= me)
		line("show", show.kind, show.side == me and 1 or 2, show.slot, secret and 0 or show.card, show.extra or "")
	end
	for index = math.max(1, #d.log - 13), #d.log do
		local entry = d.log[index]
		line("log", entry.side == 0 and 0 or entry.side == me and 1 or 2, text(player, "tcglog.", entry.key, unpack(entry.args)))
	end
	if duel.ranked then
		for _, info in ipairs(tcgRankedLines(duel, me)) do out[#out + 1] = info end
	end
	if d.over and watch then
		line("over", 1, T(player, "tour.over", d.sides[d.over.winner].name, TCG_PRIZES - #d.sides[d.over.winner].prizes, TCG_PRIZES - #d.sides[3 - d.over.winner].prizes))
	elseif d.over then
		line("over", d.over.winner == me and 1 or 0, text(player, d.over.winner == me and "tcgwin." or "tcglose.", d.over.reason))
		if duel.bet then
			for _, stake in ipairs(tcgBetLines(duel, player, me)) do out[#out + 1] = stake end
		end
	end
	return table.concat(out, "\n")
end

local function send(player, message)
	player:sendExtendedOpcode(TCG_DUEL_OPCODE, message)
end

-- ===================== Reloj =====================
-- el turno tiene su tiempo; si en medio debe responder el otro, el del turno se para
local function updateClock(duel)
	local d = duel.d
	local now = os.time()
	local waiting = d:waiting()
	if not waiting then return end
	local key, seconds
	if d.turnNo == 0 then
		key, seconds = "setup", TCG_TURN_SECONDS
	elseif waiting == d.turn then
		key, seconds = "turn" .. d.turnNo, TCG_TURN_SECONDS
	else
		key, seconds = "ask" .. d.asks[waiting].id, TCG_ASK_SECONDS
	end
	if key == duel.clockKey then return end
	if duel.clockKey and duel.clockKey:sub(1, 4) == "turn" then
		duel.pausedKey, duel.pausedLeft = duel.clockKey, math.max(5, duel.deadline - now)
	end
	duel.deadline = now + (key == duel.pausedKey and duel.pausedLeft or seconds)
	duel.clockKey = key
end

local function closeDuel(duel)
	duel.closed = true
	for i = 1, 2 do
		if duel.players[i] and duels[duel.players[i]] == duel then
			duels[duel.players[i]] = nil
		end
	end
end

local function broadcast(duel)
	-- lo apostado se reparte una sola vez, antes de ensenar el resultado
	if duel.bet and duel.d.over and not duel.settled then
		duel.settled = true
		tcgBetSettle(duel)
	end
	if duel.ranked and duel.d.over and not duel.settled then
		duel.settled = true
		tcgRankedSettle(duel)
	end
	updateClock(duel)
	for i = 1, 2 do
		local player = duel.players[i] and Player(duel.players[i])
		if player then
			send(player, buildView(duel, player, i))
		end
	end
	for id in pairs(duel.watchers) do
		local player = Player(id)
		if player then
			send(player, buildView(duel, player, 1, true))
		else
			duel.watchers[id] = nil
		end
	end
	if duel.tour and duel.d.over and not duel.settled then
		duel.settled = true
		tcgTourSettle(duel)
	end
	duel.d.hits, duel.d.shows = {}, {}
	if duel.d.over and not duel.closed then
		closeDuel(duel)
		local pupil = duel.practice and duel.d.turnNo >= 3 and duel.players[1] and Player(duel.players[1])
		if pupil then
			progressionOnPracticeDuel(pupil) -- mision "Tu primer duelo de cartas"
		end
	end
end

local function tick(duel)
	if duel.closed then return end
	local d = duel.d
	for i = 1, 2 do
		if duel.players[i] and not Player(duel.players[i]) then
			d:finish(3 - i, "left")
			return broadcast(duel)
		end
	end
	if duel.limit and os.time() > duel.limit then
		d:finish(d:ahead(), "limit")
		return broadcast(duel)
	end
	-- los que lleva el servidor (rival de practica, rellenos del torneo): una cosa por segundo
	local bot = duel.bots[1] and (d.asks[1] or d:waiting() == 1) and 1 or duel.bots[2] and (d.asks[2] or d:waiting() == 2) and 2
	if bot then
		d:botStep(bot)
		broadcast(duel)
	elseif os.time() > duel.deadline then
		local waiting = d:waiting()
		if d.turnNo == 0 then
			for i = 1, 2 do d:autoAnswer(i) end
		else
			duel.strikes[waiting] = duel.strikes[waiting] + 1
			if duel.strikes[waiting] >= TCG_MAX_STRIKES then
				d:finish(3 - waiting, "time")
			else
				local turn = d.turnNo
				if d.asks[waiting] then d:autoAnswer(waiting) end
				-- si era su propio turno, se pasa
				while not d.over and d.turnNo == turn and d.turn == waiting and d.asks[waiting] do d:autoAnswer(waiting) end
				if d.turnNo == turn and d.turn == waiting then d:pass(waiting) end
			end
		end
		broadcast(duel)
	end
	if not duel.closed then
		addEvent(tick, 1000, duel)
	end
end

-- ===================== Empezar =====================
local nextId = 0

local function startDuel(player1, player2, botDeck, bet, ranked)
	nextId = nextId + 1
	local deck1 = player1:getTcgDeck(player1:getActiveTcgDeckId())
	local deck2 = player2 and player2:getTcgDeck(player2:getActiveTcgDeckId()) or botDeck
	local duel = {
		id = nextId,
		players = {player1:getId(), player2 and player2:getId() or nil},
		strikes = {0, 0},
		bots = {[2] = not player2},
		watchers = {},
		ranked = ranked, -- tcgranked.lua: {guids, names, elo, counts, result}
		bet = bet, -- tcgbets.lua: {id, offers, guids, refund}
		d = TcgDuel.new(deck1.cards, deck2.cards, player1:getName(), player2 and player2:getName() or T(player1, "tcgduel.bot"), {[2] = not player2}),
	}
	duels[player1:getId()] = duel
	invites[player1:getId()] = nil
	if player2 then
		duels[player2:getId()] = duel
		invites[player2:getId()] = nil
	end
	duel.d:start()
	broadcast(duel)
	addEvent(tick, 1000, duel)
	return duel
end

-- la mesa de apuestas (tcgbets.lua) empieza el duelo cuando los dos han validado
function tcgStartDuel(player1, player2, bet, ranked)
	return startDuel(player1, player2, nil, bet, ranked)
end

-- duelo de torneo (tcgtournament.lua). sides: {{name, deck}, {name, deck}}; players: jugador, o false si lo lleva el servidor
function tcgStartTourDuel(sides, players, tour, seconds)
	nextId = nextId + 1
	local bots = {not players[1], not players[2]}
	local duel = {
		id = nextId, players = {}, strikes = {0, 0}, bots = bots, watchers = {}, tour = tour, limit = os.time() + seconds,
		d = TcgDuel.new(sides[1].deck, sides[2].deck, sides[1].name, sides[2].name, bots),
	}
	for i = 1, 2 do
		if players[i] then
			duel.players[i] = players[i]:getId()
			duels[duel.players[i]] = duel
			invites[duel.players[i]] = nil
		end
	end
	duel.d:start()
	broadcast(duel)
	addEvent(tick, 1000, duel)
	return duel
end

-- el torneo se cancela: el duelo se cierra sin ganador
function tcgCloseTourDuel(duel)
	closeDuel(duel)
	for _, list in ipairs({duel.players, duel.watchers}) do
		for key, value in pairs(list) do
			local player = Player(list == duel.watchers and key or value)
			if player then send(player, "none") end
		end
	end
end

-- ensena el duelo a alguien del publico
function tcgDuelShow(duel, player)
	if not duel.closed then
		send(player, buildView(duel, player, 1, true))
	end
end

-- motivo (texto) por el que este jugador no puede empezar un duelo, o nil
local function cannotPlay(player, trade)
	if player:isInTcgDuel() or player:isInTcgBet() then
		return T(player, "tcgduel.already")
	end
	if player:isInTcgTour() then
		return T(player, "tour.playing")
	end
	if trade then return nil end -- para cambiar cartas no hace falta baraja
	return player:getTcgDeckProblem(player:getActiveTcgDeckId())
end

local function onScreen(a, b)
	local p, q = a:getPosition(), b:getPosition()
	return p.z == q.z and math.abs(p.x - q.x) <= 9 and math.abs(p.y - q.y) <= 7
end

local function tell(player, message)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, message)
end

local function challenge(player, name, trade)
	local target = Player(name)
	if not target or target == player or target:getId() == player:getId() then
		return tell(player, T(player, "tcgduel.no_target"))
	end
	local problem = cannotPlay(player, trade)
	if problem then return tell(player, problem) end
	if not onScreen(player, target) then
		return tell(player, T(player, "tcgduel.far", target:getName()))
	end
	if target:isInTcgDuel() or target:isInTcgBet() or target:isInTcgTour() then
		return tell(player, T(player, "tcgduel.busy", target:getName()))
	end
	local now = os.time()
	if now - (lastInvite[player:getId()] or 0) < 5 then
		return tell(player, T(player, "tcgduel.wait"))
	end
	local pending = invites[target:getId()]
	if pending and pending.expires > now and pending.from ~= player:getId() then
		return tell(player, T(player, "tcgduel.busy", target:getName()))
	end
	lastInvite[player:getId()] = now
	invites[target:getId()] = {from = player:getId(), expires = now + TCG_INVITE_SECONDS, trade = trade}
	tell(player, T(player, trade and "tcgtrade.sent" or "tcgduel.sent", target:getName()))
	send(target, "invite|" .. clean(player:getName()) .. "|" .. TCG_INVITE_SECONDS .. (trade and "|1" or "|0"))
end

local function answerInvite(player, name, accept)
	local invite = invites[player:getId()]
	local from = invite and Player(invite.from)
	invites[player:getId()] = nil
	if not from or invite.expires < os.time() or from:getName():lower() ~= name:lower() then
		return tell(player, T(player, "tcgduel.expired"))
	end
	local rejected = invite.trade and "tcgtrade.rejected" or "tcgduel.rejected"
	if not accept then
		return tell(from, T(from, rejected, player:getName()))
	end
	local problem = cannotPlay(player, invite.trade)
	if problem then
		tell(from, T(from, rejected, player:getName()))
		return tell(player, problem)
	end
	problem = cannotPlay(from, invite.trade)
	if problem or not onScreen(player, from) then
		tell(from, problem or T(from, "tcgduel.far", player:getName()))
		return tell(player, T(player, "tcgduel.expired"))
	end
	tcgBetOpen(from, player, invite.trade)
end

-- ===================== Ordenes del cliente =====================
function tcgDuelCommand(player, param)
	local cmd, rest = param:match("^(%S+)%s*(.*)$")
	if not cmd then return end
	if cmd == "practicar" then
		local problem = cannotPlay(player)
		if problem then return tell(player, problem) end
		local duel = startDuel(player, nil, tcgLoanDecks[math.random(101, 104)])
		duel.practice = true
		return duel
	elseif cmd == "retar" then
		return challenge(player, rest)
	elseif cmd == "cambio" then
		return challenge(player, rest, true)
	elseif cmd == "aceptar" or cmd == "rechazar" then
		return answerInvite(player, rest, cmd == "aceptar")
	elseif cmd == "apuesta" then
		return tcgBetCommand(player, rest)
	elseif cmd == "clasificatoria" then
		return tcgRankedCommand(player, rest)
	elseif cmd == "torneo" then
		return tcgTourCommand(player, rest)
	end

	local duel = duels[player:getId()]
	if not duel then
		return send(player, "none")
	end
	local d, me = duel.d, sideIn(duel, player:getId())
	local a, b = rest:match("^(%d+)%s*(%d*)$")
	a, b = tonumber(a), tonumber(b)
	local ok, why
	if cmd == "rendirse" then
		d:finish(3 - me, "surrender")
		ok = true
	elseif cmd == "elegir" then
		ok = a ~= nil and d:answer(me, a)
	elseif cmd == "mano" and a and b then
		ok, why = d:play(me, a, b)
	elseif cmd == "atacar" and a and b then
		ok, why = d:attack(me, a, b)
	elseif cmd == "habilidad" and a then
		ok, why = d:ability(me, a)
	elseif cmd == "retirar" then
		ok, why = d:retreat(me)
	elseif cmd == "estadio" then
		ok, why = d:useStadium(me)
	elseif cmd == "fin" then
		ok, why = d:pass(me)
	elseif cmd ~= "ver" then
		return
	end
	if ok then
		duel.strikes[me] = 0
	elseif why then
		player:sendCancelMessage(text(player, "tcgno.", why))
	end
	broadcast(duel)
end

-- creaturescripts/scripts/logout.lua: quien se desconecta pierde
function tcgDuelOnLogout(player)
	local id = player:getId()
	local duel = duels[id]
	if duel then
		duel.d:finish(3 - sideIn(duel, id), "left")
		duel.players[sideIn(duel, id)] = nil
		broadcast(duel)
		duels[id] = nil
	end
	tcgBetOnLogout(player)
	tcgRankedOnLogout(player)
	tcgTourOnLogout(player)
	invites[id], lastInvite[id] = nil, nil
	tcgForgetDecks(player)
end
