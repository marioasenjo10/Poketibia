-- Motor del duelo de cartas TCG. Solo reglas: no sabe nada de jugadores ni de red (eso esta en tcgduelnet.lua).
-- Los efectos de cada carta estan en tcgeffects.lua.
--
-- Adaptaciones respecto al juego real (barajas de 20 y partidas cortas):
--  * 3 premios. No hay cartas de energia: al empezar tu turno, tu Pokemon activo gana 1 (quien empieza, no la gana en el primero).
--  * La energia es toda igual: un ataque se puede usar si el Pokemon tiene tantas como simbolos pide.
--  * Quedarse sin baraja no hace perder: solo se deja de robar. Tras TCG_TURN_LIMIT turnos gana quien va por delante.
--  * Los efectos que mueven cartas de energia suman o quitan energia.
--
-- Todo lo que necesita una respuesta del jugador pasa por duel:ask(); mientras haya una pregunta no se puede hacer otra cosa.

TCG_PRIZES = 3
TCG_BENCH = 5
TCG_HAND = 5
TCG_TURN_LIMIT = 30 -- entre los dos

TcgDuel = {}
TcgDuel.__index = TcgDuel

-- la carta normal con el mismo nombre: las ilustraciones especiales hacen lo mismo que ella
local baseCard = {}
do
	local byName = {}
	for n = 1, 999 do
		local card = tcgCards[n]
		if card then
			byName[card.name] = byName[card.name] or n
			baseCard[n] = byName[card.name]
		end
	end
end

function tcgBase(n)
	return baseCard[n]
end

local FOSSIL = {[152] = true, [153] = true, [154] = true}

function tcgIsFossil(n)
	return FOSSIL[baseCard[n]] == true
end

local function stageOf(n)
	local stage = tcgCards[n].stage or "B"
	return stage:sub(1, 1) == "B" and 0 or tonumber(stage:match("%d")) or 0
end

local function shuffle(list)
	for i = #list, 2, -1 do
		local j = math.random(i)
		list[i], list[j] = list[j], list[i]
	end
end

-- ===================== Pokemon en juego =====================
local Mon = {}
Mon.__index = Mon

local function newMon(n, turnNo)
	return setmetatable({n = n, cards = {n}, damage = 0, energy = 0, cond = {}, fx = {}, entered = turnNo, evolved = -1}, Mon)
end

function Mon:card() return tcgCards[self.n] end
function Mon:base() return baseCard[self.n] end
function Mon:name() return tcgCards[self.n].name end
function Mon:hp()
	-- Wigglytuff ex, Cuerpo Expansivo: 100 PS mas con energia especial (aqui, la que da un efecto y no el turno)
	return tcgCards[self.n].hp + ((self.special and self.energy > 0 and self:base() == 40) and 100 or 0)
end
function Mon:left() return math.max(0, self:hp() - self.damage) end
function Mon:stage() return tcgIsFossil(self.n) and 0 or stageOf(self.n) end
function Mon:type() return tcgCards[self.n].types and tcgCards[self.n].types[1] or "Incolora" end
function Mon:isEx() return tcgIsEx(self.n) end
function Mon:hasTool(base) return self.tool ~= nil and baseCard[self.tool] == base end
function Mon:heal(amount)
	local healed = math.min(amount, self.damage)
	self.damage = self.damage - healed
	return healed
end

-- ===================== Crear =====================
-- deck1, deck2: listas de cartas; name1, name2: nombres; bots: {[2] = true} si lo juega el servidor
function TcgDuel.new(deck1, deck2, name1, name2, bots)
	local self = setmetatable({sides = {}, turnNo = 0, turn = 0, log = {}, hits = {}, shows = {}, asks = {}, bots = bots or {}, askCount = 0}, TcgDuel)
	for i, deck in ipairs({deck1, deck2}) do
		local side = {i = i, name = i == 1 and name1 or name2, deck = {}, hand = {}, discard = {}, prizes = {}, bench = {}, turns = 0, used = {}}
		for _, n in ipairs(deck) do
			side.deck[#side.deck + 1] = n
		end
		self.sides[i] = side
	end
	return self
end

function TcgDuel:start()
	for _, side in ipairs(self.sides) do
		-- se baraja otra vez hasta que en la mano haya algun Basico
		repeat
			for _, n in ipairs(side.hand) do
				side.deck[#side.deck + 1] = n
			end
			side.hand = {}
			shuffle(side.deck)
			for _ = 1, TCG_HAND do
				side.hand[#side.hand + 1] = table.remove(side.deck)
			end
			local basic = false
			for _, n in ipairs(side.hand) do
				basic = basic or tcgIsBasic(n)
			end
		until basic
		for _ = 1, TCG_PRIZES do
			side.prizes[#side.prizes + 1] = table.remove(side.deck)
		end
	end
	self.first = math.random(2)
	self:say("first", self.sides[self.first].name)
	for _, side in ipairs(self.sides) do
		local options = {}
		for i, n in ipairs(side.hand) do
			if tcgIsBasic(n) then
				options[#options + 1] = {card = n, hand = i, score = tcgCards[n].hp}
			end
		end
		self:ask(side.i, "setup", options, false, function(option)
			table.remove(side.hand, option.hand)
			side.active = newMon(option.card, 0)
			if self.sides[1].active and self.sides[2].active then
				self:say("vs", self.sides[1].active:name(), self.sides[2].active:name())
				self:startTurn(self.first)
			end
		end)
	end
end

-- ===================== Utilidades =====================
function TcgDuel:other(i) return self.sides[3 - i] end

-- texto para el historial: clave de data/lang/tcgduel.lua ("tcglog.<key>") y sus datos
function TcgDuel:say(key, ...)
	self.log[#self.log + 1] = {key = key, args = {...}, side = self.turn}
end

function TcgDuel:mons(i)
	local side = self.sides[i]
	local list = {}
	if side.active then list[1] = side.active end
	for _, mon in ipairs(side.bench) do list[#list + 1] = mon end
	return list
end

-- pregunta a un lado: options = {{card=, mon=, text=, score=}}. Con pass=true puede no elegir (option nil).
-- Sin opciones, sigue; con una sola y obligatoria, se elige sola.
function TcgDuel:ask(i, key, options, pass, callback)
	if self.over then return end
	if #options == 0 then
		return callback(nil)
	end
	if #options == 1 and not pass and key ~= "setup" then
		return callback(options[1])
	end
	self.askCount = self.askCount + 1
	self.asks[i] = {key = key, options = options, pass = pass, callback = callback, id = self.askCount}
end

function TcgDuel:answer(i, index)
	local ask = self.asks[i]
	if not ask or self.over then return false end
	local option = ask.options[index]
	if not option and not ask.pass then return false end
	self.asks[i] = nil
	ask.callback(option)
	return true
end

-- lo que elegiria el servidor (rival de practica o jugador al que se le acaba el tiempo)
function TcgDuel:autoAnswer(i)
	local ask = self.asks[i]
	if not ask then return false end
	local best
	for index, option in ipairs(ask.options) do
		if not best or (option.score or 0) > (ask.options[best].score or 0) then best = index end
	end
	return self:answer(i, best)
end

function TcgDuel:waiting()
	if self.over then return nil end
	for i = 1, 2 do
		if self.asks[i] then return i end
	end
	return self.turn > 0 and self.turn or nil
end

function TcgDuel:coin(i)
	local heads = math.random(2) == 1
	-- Psyduck, Cavilar: al rival le salen siempre cruces
	if self.sides[i].tailsTurn == self.turnNo then heads = false end
	self:say(heads and "heads" or "tails", self.sides[i].name)
	-- slot 1: al acabar el turno (quemadura, sueno), se ve despues de los golpes
	self.shows[#self.shows + 1] = {kind = "coin", side = i, slot = self.late and 1 or 0, card = heads and 1 or 0}
	return heads
end

function TcgDuel:coins(i, count)
	local heads = 0
	for _ = 1, count do
		if self:coin(i) then heads = heads + 1 end
	end
	return heads
end

function TcgDuel:draw(i, count)
	local side, drawn = self.sides[i], 0
	for _ = 1, count do
		local n = table.remove(side.deck)
		if not n then break end
		side.hand[#side.hand + 1] = n
		drawn = drawn + 1
	end
	return drawn
end

function TcgDuel:mill(i, count)
	local side, cards = self.sides[i], {}
	for _ = 1, count do
		local n = table.remove(side.deck)
		if not n then break end
		side.discard[#side.discard + 1] = n
		cards[#cards + 1] = n
	end
	if #cards > 0 then self:say("mill", side.name, #cards) end
	return cards
end

function TcgDuel:monOptions(i, filter, score)
	local options = {}
	for slot, mon in ipairs(self:mons(i)) do
		if not filter or filter(mon) then
			options[#options + 1] = {card = mon.n, mon = mon, side = i, text = mon:left() .. "/" .. mon:hp(), score = score and score(mon) or 0}
		end
	end
	return options
end

function TcgDuel:benchOptions(i, filter)
	local active = self.sides[i].active
	return self:monOptions(i, function(mon) return mon ~= active and (not filter or filter(mon)) end,
		function(mon) return mon.energy * 100 + mon:left() end)
end

-- busca en la baraja hasta count cartas que cumplan filter y se las da a use(n); luego baraja
function TcgDuel:search(i, count, key, filter, use, done)
	local side = self.sides[i]
	local function step(left)
		local options, seen = {}, {}
		if left > 0 then
			for index, n in ipairs(side.deck) do
				if not seen[n] and filter(n) then
					seen[n] = true
					options[#options + 1] = {card = n, deck = index, score = tcgCards[n].hp or 50}
				end
			end
		end
		if #options == 0 then
			shuffle(side.deck)
			return done()
		end
		self:ask(i, key, options, true, function(option)
			if not option then
				shuffle(side.deck)
				return done()
			end
			table.remove(side.deck, option.deck)
			use(option.card)
			step(left - 1)
		end)
	end
	step(count)
end

function TcgDuel:toHand(i, n)
	local side = self.sides[i]
	side.hand[#side.hand + 1] = n
	self:say("tohand", side.name, tcgCards[n].name)
end

function TcgDuel:benchCard(i, n)
	local side = self.sides[i]
	if #side.bench >= TCG_BENCH then
		return nil
	end
	local mon = newMon(n, self.turnNo)
	side.bench[#side.bench + 1] = mon
	self:say("bench", side.name, tcgCards[n].name)
	return mon
end

-- el activo pasa a la banca y entra mon
function TcgDuel:switch(i, mon)
	local side = self.sides[i]
	for index, other in ipairs(side.bench) do
		if other == mon then
			table.remove(side.bench, index)
			break
		end
	end
	local old = side.active
	if old then
		old.cond, old.fx = {}, {}
		side.bench[#side.bench + 1] = old
	end
	side.active = mon
	self:say("switch", side.name, mon:name())
end

function TcgDuel:askSwitch(i, key, done, pass)
	self:ask(i, key, self:benchOptions(i), pass, function(option)
		if option then self:switch(i, option.mon) end
		done(option ~= nil)
	end)
end

-- saca un Pokemon del juego (con todas sus cartas) al descarte o a la lista dada
function TcgDuel:removeMon(i, mon, to)
	local side = self.sides[i]
	to = to or side.discard
	for _, n in ipairs(mon.cards) do to[#to + 1] = n end
	if mon.tool then to[#to + 1] = mon.tool end
	if side.active == mon then
		side.active = nil
	else
		for index, other in ipairs(side.bench) do
			if other == mon then table.remove(side.bench, index) break end
		end
	end
end

-- ===================== Estados y efectos temporales =====================
-- condiciones: psn brn slp par cnf (las tres ultimas se sustituyen entre si)
function TcgDuel:setCond(mon, cond)
	if tcgIsFossil(mon.n) then return end
	if cond == "slp" or cond == "par" or cond == "cnf" then
		mon.cond.slp, mon.cond.par, mon.cond.cnf = nil, nil, nil
	end
	mon.cond[cond] = true
	self:show("cond", mon, cond)
	self:say(cond, mon:name())
end

-- efecto con caducidad: turns = 1 dura hasta el final del siguiente turno, 2 hasta el del otro
function TcgDuel:setFx(mon, key, value, turns)
	mon.fx[key] = {value = value, untilTurn = self.turnNo + turns, from = self.turnNo + 1}
end

function TcgDuel:fx(mon, key)
	local fx = mon.fx[key]
	if fx and self.turnNo <= fx.untilTurn and self.turnNo >= fx.from then return fx.value end
	return nil
end

function TcgDuel:inPlay(i, base)
	for _, mon in ipairs(self:mons(i)) do
		if mon:base() == base then return mon end
	end
	return nil
end

-- los efectos (no el dano) de un ataque rival no llegan a este Pokemon
function TcgDuel:shielded(mon)
	return self:fx(mon, "safe") or mon:base() == 14 -- Kakuna, Capullo Caparazon
end

function TcgDuel:sideOf(mon)
	for i = 1, 2 do
		for _, other in ipairs(self:mons(i)) do
			if other == mon then return i end
		end
	end
	return nil
end

function TcgDuel:addEnergy(mon, count)
	mon.energy = mon.energy + count
	mon.special = true
	self:say("energy", mon:name(), count)
end

function TcgDuel:loseEnergy(mon, count)
	local lost = math.min(count, mon.energy)
	mon.energy = mon.energy - lost
	if lost > 0 then self:say("loseenergy", mon:name(), lost) end
	return lost
end

-- ===================== Dano =====================
-- contadores directos (veneno, efectos): sin debilidad ni protecciones
-- casilla de un Pokemon en el tapete: 1 el activo, 2 a 6 la banca
function TcgDuel:slotOf(mon)
	local i = self:sideOf(mon)
	if not i then return nil end
	for slot, other in ipairs(self:mons(i)) do
		if other == mon then return i, self.sides[i].active and slot or slot + 1 end
	end
end

-- jugada que el cliente anima: "attack", "ability", "ko", "evolve" (extra: carta de antes) o "cond" (extra: estado).
-- Se guarda la casilla de ahora: al enviarla puede haber cambiado
function TcgDuel:show(kind, mon, extra)
	local i, slot = self:slotOf(mon)
	if i then self.shows[#self.shows + 1] = {kind = kind, side = i, slot = slot, card = mon.n, extra = extra} end
end

-- golpe que ensena el cliente. kind: 0 dano suelto (veneno, quemadura...), 1 ataque, 2 ataque con debilidad
function TcgDuel:addHit(mon, amount, kind, by)
	local i, slot = self:slotOf(mon)
	if i then self.hits[#self.hits + 1] = {side = i, slot = slot, card = mon.n, amount = amount, kind = kind, by = by and by.n or 0} end
end

function TcgDuel:hurt(mon, amount)
	if amount <= 0 then return end
	mon.damage = mon.damage + amount
	self:addHit(mon, amount, 0)
end

-- dano de un ataque. opts.bench: objetivo en banca (sin debilidad); opts.pure: ignora debilidad, resistencia y efectos;
-- opts.noresist: ignora la resistencia
function TcgDuel:strike(c, target, base, opts)
	opts = opts or {}
	if base <= 0 or not target then return 0 end
	local i = self:sideOf(target)
	local card = target:card()
	local amount = base
	local note
	if not opts.pure then
		if self:fx(target, "safe") or self:fx(target, "nodamage") or (self:fx(target, "nobasic") and c.atk:stage() == 0) then
			self:say("prevent", target:name())
			return 0
		end
		-- Mr. Mime, Barrera Mimetica
		if target:base() == 122 and c.o.active == target and target.energy == c.atk.energy then
			self:say("prevent", target:name())
			return 0
		end
	end
	if not opts.bench then
		amount = amount + (self:fx(c.atk, "plus") or 0)
		if c.atk:name() == "Marowak" then
			-- Cubone, Ovacion Osea
			for _, mon in ipairs(c.s.bench) do
				if mon:base() == 104 then amount = amount + 30 end
			end
		end
		if not opts.pure then
			local weak = target.weakType or (card.weakness and card.weakness:match("^(%S+)"))
			if weak == c.atk:type() and not (target:hasTool(164) and target:stage() == 0) then
				local times = self:inPlay(c.me, 141) and 4 or 2 -- Kabutops, Modo Ancestral
				amount = amount * times
				note = "weak"
			end
			local resist = card.resistance and card.resistance:match("^(%S+)")
			if resist == c.atk:type() and not opts.noresist then
				amount = amount - (tonumber(card.resistance:match("%-(%d+)")) or 30)
				note = "resist"
			end
		end
	end
	if not opts.pure then
		if target:base() == 9 or target:base() == 152 then amount = amount - 30 end      -- Blastoise ex, Fosil Domo
		if target:hasTool(165) and target:stage() == 1 then amount = amount - 30 end    -- Cinturon Rigido
		amount = amount - (self:fx(target, "armor") or 0)
	end
	amount = math.max(0, amount)
	if amount == 0 then
		self:say("nodamage", target:name())
		return 0
	end
	target.damage = target.damage + amount
	target.byAttack = c.atk
	self:addHit(target, amount, note == "weak" and 2 or 1, c.atk)
	self:say(note == "weak" and "hitweak" or "hit", target:name(), amount)
	if self.sides[i].active == target then
		if target:base() == 107 then       -- Hitmonchan, Contragolpe
			self:hurt(c.atk, 30)
			self:say("hit", c.atk:name(), 30)
		end
		if self:fx(target, "reflect") then -- Mewtwo, Barrera Reflectante
			self:hurt(c.atk, amount)
			self:say("hit", c.atk:name(), amount)
		end
	end
	return amount
end

-- ===================== Fuera de Combate y premios =====================
function TcgDuel:finish(winner, reason)
	if self.over then return end
	self.over = {winner = winner, reason = reason}
	self.asks = {}
	self:say("win", self.sides[winner].name)
end

function TcgDuel:takePrizes(i, count)
	local side = self.sides[i]
	local taken = 0
	for _ = 1, count do
		local n = table.remove(side.prizes)
		if not n then break end
		side.hand[#side.hand + 1] = n
		taken = taken + 1
		self.shows[#self.shows + 1] = {kind = "prize", side = i, slot = #side.prizes + 1, card = n}
		-- Chansey, Regalo Fortuito: solo en tu turno (lo pregunta checkKo)
		if baseCard[n] == 113 and self.turn == i and not self.checkup then side.gifts = (side.gifts or 0) + 1 end
	end
	if taken > 0 then self:say("prize", side.name, taken) end
end

-- Chansey, Regalo Fortuito: la que sale en los premios puede ir a la banca; si sale cara, otro premio. Luego done()
function TcgDuel:prizeGifts(done)
	local i = self.turn
	local side = self.sides[i]
	if not side or (side.gifts or 0) == 0 or #side.prizes == 0 then
		if side then side.gifts = 0 end
		return done()
	end
	side.gifts = side.gifts - 1
	local index
	for k, n in ipairs(side.hand) do
		if baseCard[n] == 113 then index = k end
	end
	if not index or #side.bench >= TCG_BENCH then return self:prizeGifts(done) end
	local n = side.hand[index]
	self:ask(i, "gift", {{card = n}}, true, function(option)
		if option then
			table.remove(side.hand, index)
			self:say("ability", tcgCards[n].name, tcgCards[n].abilities and tcgCards[n].abilities[1].name or "")
			self:benchCard(i, n)
			if self:coin(i) then self:takePrizes(i, 1) end
		end
		self:prizeGifts(done)
	end)
end

-- retira los Pokemon sin PS, da premios, mira si hay ganador y pide nuevo activo; luego done()
function TcgDuel:checkKo(done, extraPrizes)
	if self.over then return end
	local again
	repeat
		again = false
		for i = 1, 2 do
			for _, mon in ipairs(self:mons(i)) do
				if mon.damage >= mon:hp() then
					local killer = mon.byAttack
					local saved = false
					if killer and mon:base() == 68 and self:coin(i) then -- Machamp, Agallas
						mon.damage = mon:hp() - 10
						saved = true
					end
					if not saved then
						self:say("ko", mon:name())
						self:show("ko", mon)
						if killer then
							if mon.energy > 0 and mon:type() == "Rayo" then -- Raichu, Toma de Tierra
								for _, friend in ipairs(self:mons(i)) do
									if friend ~= mon and friend:base() == 26 and friend.damage < friend:hp() then
										self:addEnergy(friend, 1)
										break
									end
								end
							end
							if mon:base() == 110 and self.sides[i].active == mon and self:sideOf(killer) and self:coin(i) then -- Weezing
								killer.damage = math.max(killer.damage, killer:hp())
								again = true
							end
						end
						local prizes = mon:isEx() and 2 or 1
						if killer and extraPrizes and self:sideOf(killer) == 3 - i then
							prizes = prizes + extraPrizes
							extraPrizes = nil
						end
						self:removeMon(i, mon)
						self:takePrizes(3 - i, prizes)
					end
				end
				mon.byAttack = nil
			end
		end
	until not again
	self:prizeGifts(function() self:afterKo(done) end)
end

-- mira si hay ganador y pide nuevo activo a quien se haya quedado sin el; luego done()
function TcgDuel:afterKo(done)
	if self.over then return end
	local won = {}
	for i = 1, 2 do
		won[i] = (#self.sides[i].prizes == 0 and 1 or 0) + (#self:mons(3 - i) == 0 and 1 or 0)
	end
	if won[1] > 0 or won[2] > 0 then
		local winner = won[1] > won[2] and 1 or won[2] > won[1] and 2 or self.turn
		return self:finish(winner, #self.sides[winner].prizes == 0 and "prizes" or "nomons")
	end

	local function promote(i)
		if i > 2 then return done() end
		if self.sides[i].active then return promote(i + 1) end
		self:ask(i, "promote", self:benchOptions(i), false, function(option)
			self:switch(i, option.mon)
			promote(i + 1)
		end)
	end
	promote(1)
end

-- ===================== Turnos =====================
-- quien va ganando: menos premios por coger; si empatan, mas PS en la mesa; si no, quien empezo segundo
function TcgDuel:ahead()
	local score = {}
	for i = 1, 2 do
		score[i] = -10000 * #self.sides[i].prizes
		for _, mon in ipairs(self:mons(i)) do
			score[i] = score[i] + math.max(0, mon:left())
		end
	end
	if score[1] ~= score[2] then
		return score[1] > score[2] and 1 or 2
	end
	return self.turn
end

function TcgDuel:startTurn(i)
	if self.over then return end
	if self.turnNo >= TCG_TURN_LIMIT then
		return self:finish(self:ahead(), "limit")
	end
	self.turnNo = self.turnNo + 1
	self.turn = i
	self.late = false
	local side = self.sides[i]
	side.turns = side.turns + 1
	side.used = {}
	self:say("turn", side.name)
	self:draw(i, 1) -- sin cartas en la baraja no se roba, y nada mas
	if self.turnNo > 1 then
		if side.active.energy == 0 then side.active.special = nil end
		side.active.energy = side.active.energy + 1
	end
end

function TcgDuel:endTurn()
	if self.over then return end
	self.busy = true
	self.late = true
	local i = self.turn
	local active = self.sides[i].active
	if active then
		active.cond.par = nil
		if active:hasTool(163) and active:heal(20) > 0 then -- Restos
			self:say("heal", active:name(), 20)
		end
		local delayed = self:fx(active, "delayed")          -- Victreebel, Acido de Accion Lenta
		if delayed then
			self:hurt(active, delayed)
			self:say("hit", active:name(), delayed)
			active.fx.delayed = nil
		end
	end
	for s = 1, 2 do
		local mon = self.sides[s].active
		if mon then
			if mon.cond.psn then
				self:hurt(mon, 10)
				self:say("psnhit", mon:name(), 10)
			end
			if mon.cond.brn then
				self:hurt(mon, 20)
				self:say("brnhit", mon:name(), 20)
				if self:coin(s) then
					mon.cond.brn = nil
					self:say("cured", mon:name())
				end
			end
			if mon.cond.slp and self:coin(s) then
				mon.cond.slp = nil
				self:say("wakes", mon:name())
			end
		end
	end
	self.checkup = true
	self:checkKo(function()
		self.checkup = false
		self.busy = false
		self:startTurn(3 - i)
	end)
end

-- ===================== Que se puede hacer =====================
function TcgDuel:canAct(i)
	return not self.over and self.turn == i and not self.busy and not self.asks[1] and not self.asks[2]
end

function TcgDuel:evolveTargets(i, n)
	local from = tcgCards[n].evolveFrom
	local side, list = self.sides[i], {}
	if not from or stageOf(n) == 0 then return list end
	for _, mon in ipairs(self:mons(i)) do
		if mon:name() == from and mon.entered ~= self.turnNo and mon.evolved ~= self.turnNo then
			-- nadie evoluciona en su primer turno (salvo Spearow si sale en segundo lugar)
			if side.turns > 1 or (mon:base() == 21 and i ~= self.first) then
				list[#list + 1] = mon
			end
		end
	end
	return list
end

local TRAINER_SUPPORTER, TRAINER_TOOL, TRAINER_STADIUM, TRAINER_ITEM = "Partidario", "Herramienta", "Estadio", "Objeto"

-- devuelve true, o false y el motivo
function TcgDuel:canPlay(i, n)
	local side, card = self.sides[i], tcgCards[n]
	if not card.trainerType then
		if tcgIsBasic(n) then
			if #side.bench >= TCG_BENCH then return false, "benchfull" end
			return true
		end
		if #self:evolveTargets(i, n) == 0 then return false, "noevolve" end
		return true
	end
	if tcgIsFossil(n) then
		if #side.bench >= TCG_BENCH then return false, "benchfull" end
		return true
	end
	if card.trainerType == TRAINER_ITEM and (side.noItems or -1) == self.turnNo then return false, "noitems" end
	if card.trainerType == TRAINER_SUPPORTER and side.used.supporter then return false, "onesupporter" end
	if card.trainerType == TRAINER_TOOL then
		for _, mon in ipairs(self:mons(i)) do
			if not mon.tool then return true end
		end
		return false, "notarget"
	end
	if card.trainerType == TRAINER_STADIUM then
		if self.stadium and baseCard[self.stadium] == baseCard[n] then return false, "samestadium" end
		local rival = self:other(i).active
		if rival and rival:base() == 153 then return false, "notarget" end -- Fosil Helix
		return true
	end
	local trainer = tcgTrainers[baseCard[n]]
	if not trainer then return false, "notyet" end
	if trainer.can and not trainer.can(self, i, side, self:other(i)) then return false, "notarget" end
	return true
end

function TcgDuel:retreatCost(i)
	local side = self.sides[i]
	local mon = side.active
	if not mon then return 0 end
	local base = mon:base()
	if (base == 144 or base == 145 or base == 146) and mon.energy > 0 then return 0 end -- aves: Flotacion
	if self:inPlay(i, 149) then return 0 end                                            -- Dragonite
	if mon:hasTool(155) and mon:stage() == 2 then return 0 end                          -- Globo Helio
	return (mon:card().retreat or 0) + (self:fx(mon, "retreatplus") or 0)
end

function TcgDuel:canRetreat(i)
	local side = self.sides[i]
	local mon = side.active
	if side.used.retreat then return false, "oneretreat" end
	if #side.bench == 0 then return false, "nobench" end
	local rival = self:other(i).active
	if tcgIsFossil(mon.n) or self:fx(mon, "noretreat") or (rival and rival:base() == 139) then return false, "noretreat" end
	if mon.cond.slp or mon.cond.par then return false, "cond" end
	if mon.energy < self:retreatCost(i) then return false, "energy" end
	return true
end

function TcgDuel:attackCost(i, mon, attack)
	if mon:base() == 34 and self:inPlay(i, 31) then return 0 end -- Nidoking con Nidoqueen
	return #(attack.cost or {}) + (self:fx(mon, "costplus") or 0)
end

function TcgDuel:canAttack(i, mon, attack)
	local side = self.sides[i]
	-- Alakazam ex, Mano Dimensional: tambien desde la banca
	if mon ~= side.active and not (attack.effect or ""):find("incluso si este Pok.mon est. en la Banca") then return false, "bench" end
	if self:fx(mon, "noattack") then return false, "noattack" end
	if mon.cond.slp or mon.cond.par then return false, "cond" end
	if mon.energy < self:attackCost(i, mon, attack) then return false, "energy" end
	return true
end

-- ===================== Acciones =====================
local function handFind(side, index, n)
	return side.hand[index] == n
end

function TcgDuel:play(i, index, n)
	if not self:canAct(i) then return false, "notyourturn" end
	local side = self.sides[i]
	if not handFind(side, index, n) then return false, "gone" end
	local ok, why = self:canPlay(i, n)
	if not ok then return false, why end
	local card = tcgCards[n]
	if tcgIsBasic(n) or tcgIsFossil(n) then
		table.remove(side.hand, index)
		self:benchCard(i, n)
		return true
	end
	if not card.trainerType then
		local options = {}
		for _, mon in ipairs(self:evolveTargets(i, n)) do
			options[#options + 1] = {card = mon.n, mon = mon, side = i, text = mon:left() .. "/" .. mon:hp(), score = (mon == side.active and 1000 or 0) + mon.energy * 100}
		end
		self:ask(i, "evolve", options, false, function(option)
			table.remove(side.hand, index)
			local mon = option.mon
			self:say("evolve", mon:name(), card.name)
			local before = mon.n
			mon.cards[#mon.cards + 1] = n
			mon.n, mon.evolved, mon.cond, mon.fx, mon.weakType = n, self.turnNo, {}, {}, nil
			self:show("evolve", mon, before)
			local ability = tcgOnEvolve[baseCard[n]]
			if ability then ability(self, i, mon) end
		end)
		return true
	end
	if card.trainerType == TRAINER_TOOL then
		self:ask(i, "tool", self:monOptions(i, function(mon) return not mon.tool end, function(mon) return mon == side.active and 1 or 0 end), false, function(option)
			table.remove(side.hand, index)
			option.mon.tool = n
			self:say("trainer", side.name, card.name)
		end)
		return true
	end
	table.remove(side.hand, index)
	self:say("trainer", side.name, card.name)
	if card.trainerType == TRAINER_STADIUM then
		if self.stadium then
			local owner = self.sides[self.stadiumOwner]
			owner.discard[#owner.discard + 1] = self.stadium
		end
		self.stadium, self.stadiumOwner = n, i
		return true
	end
	if card.trainerType == TRAINER_SUPPORTER then
		side.used.supporter = baseCard[n]
	end
	side.discard[#side.discard + 1] = n
	tcgTrainers[baseCard[n]].use(self, i, side, self:other(i))
	return true
end

function TcgDuel:retreat(i)
	if not self:canAct(i) then return false, "notyourturn" end
	local ok, why = self:canRetreat(i)
	if not ok then return false, why end
	local side = self.sides[i]
	local cost = self:retreatCost(i)
	self:ask(i, "retreat", self:benchOptions(i), true, function(option)
		if not option then return end
		side.active.energy = side.active.energy - cost
		side.used.retreat = true
		self:switch(i, option.mon)
	end)
	return true
end

function TcgDuel:pass(i)
	if not self:canAct(i) then return false, "notyourturn" end
	self:endTurn()
	return true
end

function TcgDuel:ability(i, slot)
	if not self:canAct(i) then return false, "notyourturn" end
	local mon = self:mons(i)[slot]
	local ability = mon and tcgAbilities[mon:base()]
	if not ability or not self:canAbility(i, mon) then return false, "notarget" end
	mon.usedAbility = self.turnNo
	self:say("ability", mon:name(), mon:card().abilities[1].name)
	self:show("ability", mon)
	ability.use(self, i, mon)
	return true
end

function TcgDuel:canAbility(i, mon)
	local ability = tcgAbilities[mon:base()]
	if not ability or mon.usedAbility == self.turnNo then return false end
	if ability.active and self.sides[i].active ~= mon then return false end
	return not ability.can or ability.can(self, i, mon)
end

-- estadio Camino de Bicis: una vez por turno, 1 energia de tu activo por 1 carta
function TcgDuel:canStadium(i)
	local side = self.sides[i]
	return self.stadium ~= nil and baseCard[self.stadium] == 157 and not side.used.stadium and side.active ~= nil and side.active.energy > 0 and #side.deck > 0
end

function TcgDuel:useStadium(i)
	if not self:canAct(i) then return false, "notyourturn" end
	if not self:canStadium(i) then return false, "notarget" end
	local side = self.sides[i]
	side.used.stadium = true
	self:loseEnergy(side.active, 1)
	self:draw(i, 1)
	self:say("draw", side.name, 1)
	return true
end

function TcgDuel:attack(i, slot, attackIndex)
	if not self:canAct(i) then return false, "notyourturn" end
	local side = self.sides[i]
	local mon = self:mons(i)[slot]
	local attack = mon and mon:card().attacks and mon:card().attacks[attackIndex]
	if not attack then return false, "gone" end
	local ok, why = self:canAttack(i, mon, attack)
	if not ok then return false, why end
	self.busy = true
	self:say("attack", mon:name(), attack.name)
	local c = {d = self, me = i, op = 3 - i, s = side, o = self:other(i), atk = mon, def = self:other(i).active}
	local function finish()
		self:checkKo(function() self:endTurn() end, c.extraPrizes)
	end
	-- Seadra, Tinta Cegadora: dos caras o el ataque falla
	if self:fx(mon, "blind") and self:coins(i, 2) < 2 then
		self:say("fails")
		finish()
		return true
	end
	if mon.cond.cnf and not self:coin(i) then
		self:hurt(mon, 30)
		self:say("confused", mon:name(), 30)
		finish()
		return true
	end
	self:show("attack", mon)
	self:runAttack(c, attack, finish)
	return true
end

-- dano y efecto de un ataque ya permitido (Mew lo usa para copiar otro)
function TcgDuel:runAttack(c, attack, done)
	local base = tonumber((attack.damage or ""):match("%d+")) or 0
	local effect = tcgAttackEffect(attack.effect)
	c.attack = attack
	if effect and effect.before then
		base = effect.before(c, base) or 0
	end
	if c.failed then
		self:say("fails")
		return done()
	end
	c.dealt = self:strike(c, c.def, base, effect and effect.opts)
	if effect and effect.after then
		return effect.after(c, done)
	end
	done()
end

-- ===================== Rival de practica =====================
-- hace una sola cosa por llamada, para que se vea paso a paso; devuelve false si no le toca
function TcgDuel:botStep(i)
	if self.over then return false end
	if self.asks[i] then return self:autoAnswer(i) end
	if not self:canAct(i) then return false end
	local side = self.sides[i]
	for index, n in ipairs(side.hand) do
		if self:canPlay(i, n) then
			local base = baseCard[n]
			local trainer = tcgTrainers[base]
			local want = true
			if tcgIsBasic(n) then want = #side.bench < 3 end
			if trainer and trainer.bot then want = trainer.bot(self, i, side, self:other(i)) end
			if want then return self:play(i, index, n) end
		end
	end
	for slot, mon in ipairs(self:mons(i)) do
		local ability = tcgAbilities[mon:base()]
		if ability and ability.bot and self:canAbility(i, mon) then return self:ability(i, slot) end
	end
	local best, bestSlot, bestIndex = 0, nil, nil
	for slot, mon in ipairs(self:mons(i)) do
		for index, attack in ipairs(mon:card().attacks or {}) do
			if self:canAttack(i, mon, attack) then
				local score = 1 + (tonumber((attack.damage or ""):match("%d+")) or 0) + ((attack.effect or "") ~= "" and 8 or 0)
				if score > best then best, bestSlot, bestIndex = score, slot, index end
			end
		end
	end
	if bestSlot then return self:attack(i, bestSlot, bestIndex) end
	return self:pass(i)
end
