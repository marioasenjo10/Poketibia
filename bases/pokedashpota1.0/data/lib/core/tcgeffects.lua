-- Efectos de las cartas TCG para el motor (tcgduel.lua).
-- Los ataques se reconocen por su texto en espanol (tcgcards_data.lua); un punto en el patron vale por una letra con tilde.
-- Cada efecto puede tener:
--   before(c, base) -> dano      antes de pegar (cambia el dano; c.failed = true: el ataque no hace nada)
--   after(c, done)               despues de pegar; llama a done() al terminar
--   opts                         opciones de TcgDuel:strike
-- c: d duelo, me/op numero de cada lado, s/o los lados, atk/def los Pokemon, dealt dano hecho

local unpack = unpack or table.unpack

-- ===================== Piezas comunes =====================
local function after(fn) return {after = function(c, done) fn(c) done() end} end
local function before(fn) return {before = fn} end

local function affect(c, fn)
	if c.d:shielded(c.def) then
		c.d:say("prevent", c.def:name())
	else
		fn(c.def)
	end
end

local CONDS = {{"Envenenado", "psn"}, {"Quemado", "brn"}, {"Dormido", "slp"}, {"Paralizado", "par"}, {"Confundido", "cnf"}}

local function condsIn(text)
	local list = {}
	for _, cond in ipairs(CONDS) do
		if text:find(cond[1], 1, true) then list[#list + 1] = cond[2] end
	end
	return list
end

local function applyConds(c, conds)
	affect(c, function(mon)
		for _, cond in ipairs(conds) do c.d:setCond(mon, cond) end
	end)
end

local function isType(kind)
	return function(n) return tcgIsPokemon(n) and tcgCards[n].types ~= nil and tcgCards[n].types[1] == kind end
end

-- elige un Pokemon rival y le hace dano (en banca, sin debilidad)
local function snipe(c, amount, options, done)
	c.d:ask(c.me, "target", options, false, function(option)
		if option then
			c.d:strike(c, option.mon, amount, {bench = option.mon ~= c.o.active})
		end
		done(option)
	end)
end

-- el objetivo que mejor le viene a quien ataca: el que menos PS tenga
local function weakest(mon) return 1000 - mon:left() end

local function gust(c, done, chooser)
	-- el rival cambia de activo; chooser = quien elige
	if #c.o.bench == 0 then return done() end
	if c.d:shielded(c.def) then
		c.d:say("prevent", c.def:name())
		return done()
	end
	c.d:ask(chooser, chooser == c.op and "promote" or "gust", c.d:benchOptions(c.op), false, function(option)
		-- (un activo que ya no tiene PS sigue contando como derrotado: se retira despues)
		c.d:switch(c.op, option.mon)
		done()
	end)
end

-- reparte contadores de 10 en 10 entre los Pokemon de una lista
local function spread(c, count, options, done)
	local function step(left)
		if left == 0 then return done() end
		local list = options()
		c.d:ask(c.me, "spread", list, false, function(option)
			if not option then return done() end
			c.d:hurt(option.mon, 10)
			c.d:say("hit", option.mon:name(), 10)
			step(left - 1)
		end)
	end
	step(count)
end

-- ===================== Ataques =====================
-- se usa el primero cuyo patron aparezca en el texto: van de lo mas concreto a lo mas general
local EFFECTS = {
	-- buscar y robar
	{"^Busca en tu baraja hasta (%d) Pok.mon B.sicos y ponlos en tu Banca", function(k) return {after = function(c, done)
		c.d:search(c.me, math.min(tonumber(k), TCG_BENCH - #c.s.bench), "searchbench", tcgIsBasic, function(n) c.d:benchCard(c.me, n) end, done) end} end},
	{"^Busca en tu baraja 1 Pok.mon B.sico y ponlo en tu Banca", function() return {after = function(c, done)
		c.d:search(c.me, math.min(1, TCG_BENCH - #c.s.bench), "searchbench", tcgIsBasic, function(n) c.d:benchCard(c.me, n) end, done) end} end},
	{"hasta 3 Clefairy", function() return {after = function(c, done)
		c.d:search(c.me, math.min(3, TCG_BENCH - #c.s.bench), "searchbench", function(n) return tcgBase(n) == 35 end, function(n) c.d:benchCard(c.me, n) end, done) end} end},
	{"^Lanza 2 monedas. Busca en tu baraja una cantidad de Pok.mon Planta", function() return {after = function(c, done)
		local heads = c.d:coins(c.me, 2)
		local plant = isType("Planta")
		-- solo Basicos: una evolucion suelta en la banca no podria estar ahi con nuestras reglas
		c.d:search(c.me, math.min(heads, TCG_BENCH - #c.s.bench), "searchbench", function(n) return tcgIsBasic(n) and plant(n) end, function(n) c.d:benchCard(c.me, n) end, done) end} end},
	{"^Busca en tu baraja hasta 3 Pok.mon de diferentes tipos", function() return {after = function(c, done)
		local taken = {}
		c.d:search(c.me, 3, "searchhand", function(n) return tcgIsPokemon(n) and not taken[tcgCards[n].types[1]] end,
			function(n) taken[tcgCards[n].types[1]] = true c.d:toHand(c.me, n) end, done) end} end},
	{"^Busca en tu baraja hasta (%d) Pok.mon, ens..alos", function(k) return {after = function(c, done)
		c.d:search(c.me, tonumber(k), "searchhand", tcgIsPokemon, function(n) c.d:toHand(c.me, n) end, done) end} end},
	{"^Busca en tu baraja hasta (%d) cartas y ponlas en tu mano", function(k) return {after = function(c, done)
		c.d:search(c.me, tonumber(k), "searchhand", function() return true end, function(n) c.s.hand[#c.s.hand + 1] = n end, done) end} end},
	{"^Busca en tu baraja 1 carta de Partidario", function() return {after = function(c, done)
		c.d:search(c.me, 1, "searchhand", function(n) return tcgCards[n].trainerType == "Partidario" end, function(n) c.d:toHand(c.me, n) end, done) end} end},
	{"^Roba (%d) cartas?%.", function(k) return after(function(c) c.d:say("draw", c.s.name, c.d:draw(c.me, tonumber(k))) end) end},
	{"^Lanza 1 moneda hasta que salga cruz. Por cada cara, roba 1 carta", function() return after(function(c)
		while c.d:coin(c.me) do
			if c.d:draw(c.me, 1) == 0 then break end
		end end) end},
	{"^Pon hasta 4 Pok.mon de tu pila de descartes en tu mano", function() return {after = function(c, done)
		local function step(left)
			local options = {}
			for index, n in ipairs(c.s.discard) do
				if left > 0 and tcgIsPokemon(n) then options[#options + 1] = {card = n, index = index, score = tcgCards[n].hp} end
			end
			if #options == 0 then return done() end
			c.d:ask(c.me, "rescue", options, true, function(option)
				if not option then return done() end
				c.d:toHand(c.me, table.remove(c.s.discard, option.index))
				step(left - 1)
			end)
		end
		step(4) end} end},
	{"^Pon hasta 2 cartas de Objeto de tu pila de descartes en tu mano", function() return {after = function(c, done)
		local function step(left)
			local options = {}
			for index, n in ipairs(c.s.discard) do
				if left > 0 and tcgCards[n].trainerType == "Objeto" then options[#options + 1] = {card = n, index = index} end
			end
			if #options == 0 then return done() end
			c.d:ask(c.me, "rescue", options, true, function(option)
				if not option then return done() end
				c.d:toHand(c.me, table.remove(c.s.discard, option.index))
				step(left - 1)
			end)
		end
		if c.d:inPlay(c.op, 27) then -- Sandshrew, Pantalla de Arena
			c.d:say("sandscreen")
			return done()
		end
		step(2) end} end},

	-- energia (las cartas de energia de las reglas reales son energia directa)
	{"^Pon hasta 3 cartas de Energ.a Agua B.sica de tu pila", function() return after(function(c) c.d:addEnergy(c.atk, 1) end) end},
	{"^Busca en tu baraja 1 carta de Energ.a Rayo", function() return after(function(c) c.d:addEnergy(c.atk, 1) end) end},
	{"^Une hasta 2 cartas de Energ.a Fuego", function() return after(function(c) c.d:addEnergy(c.atk, 1) end) end},
	{"^Lanza 1 moneda. Si sale cara, busca en tu baraja hasta 2 cartas de Energ.a Agua", function() return after(function(c)
		if c.d:coin(c.me) then c.d:addEnergy(c.atk, 2) end end) end},
	{"^Une 1 carta de Energ.a Planta B.sica", function() return {after = function(c, done)
		c.d:ask(c.me, "energy", c.d:benchOptions(c.me), false, function(option)
			if option then c.d:addEnergy(option.mon, 1) end
			done()
		end) end} end},
	{"^Descarta hasta 2 cartas de Energ.a Agua B.sica de tu mano. Este ataque hace (%d+)", function(k) return before(function(c)
		return tonumber(k) * c.d:loseEnergy(c.atk, 2) end) end},
	{"^Descarta 2 Energ.as Fuego de este Pok.mon. Este ataque hace (%d+)", function(k) return {after = function(c, done)
		c.d:loseEnergy(c.atk, 2)
		snipe(c, tonumber(k), c.d:monOptions(c.op, function(mon) return mon ~= c.o.active end, weakest), function() done() end) end} end},
	{"^Descarta (%d) Energ.as? .-de este Pok.mon", function(k) return after(function(c) c.d:loseEnergy(c.atk, tonumber(k)) end) end},
	{"^Descarta 1 Energ.a Agua del Pok.mon Activo", function() return after(function(c)
		if c.def:type() == "Agua" then affect(c, function(mon) c.d:loseEnergy(mon, 1) end) end end) end},
	{"^Descarta 1 Energ.a del Pok.mon Activo", function() return after(function(c) affect(c, function(mon) c.d:loseEnergy(mon, 1) end) end) end},
	{"^Pon 1 Energ.a unida al Pok.mon Activo de tu rival en su mano", function() return after(function(c) affect(c, function(mon) c.d:loseEnergy(mon, 1) end) end) end},
	{"^Lanza 1 moneda. Si sale cara, descarta 1 Energ.a del", function() return after(function(c)
		if c.d:coin(c.me) then affect(c, function(mon) c.d:loseEnergy(mon, 1) end) end end) end},

	-- curar
	{"^Cura (%d+) puntos de da.o a este Pok.mon, y este se recupera", function(k) return after(function(c)
		c.d:say("heal", c.atk:name(), c.atk:heal(tonumber(k)))
		c.atk.cond = {} end) end},
	{"^Cura (%d+) puntos de da.o a este Pok.mon", function(k) return after(function(c) c.d:say("heal", c.atk:name(), c.atk:heal(tonumber(k))) end) end},

	-- dano segun la mesa
	{"^Si este Pok.mon tiene alg.n contador de da.o sobre .l, este ataque hace (%d+)", function(k) return before(function(c, base)
		return base + (c.atk.damage > 0 and tonumber(k) or 0) end) end},
	{"^Si el Pok.mon Activo de tu rival ya tiene alg.n contador de da.o sobre .l, este ataque hace (%d+)", function(k) return before(function(c, base)
		return base + (c.def.damage > 0 and tonumber(k) or 0) end) end},
	{"^Si el Pok.mon Activo de tu rival es un Pok.mon Planta, este ataque hace (%d+)", function(k) return before(function(c, base)
		return base + (c.def:type() == "Planta" and tonumber(k) or 0) end) end},
	{"^Si el Pok.mon Activo de tu rival es un Pok.mon ex .-hace (%d+)", function(k) return before(function(c, base)
		return base + (c.def:isEx() and tonumber(k) or 0) end) end},
	{"^Este ataque hace (%d+) puntos de da.o m.s por cada contador de da.o en el Pok.mon Activo", function(k) return before(function(c, base)
		return base + tonumber(k) * math.floor(c.def.damage / 10) end) end},
	{"^Este ataque hace (%d+) puntos de da.o m.s por cada contador de da.o en este", function(k) return before(function(c, base)
		return base + tonumber(k) * math.floor(c.atk.damage / 10) end) end},
	{"^Este ataque hace (%d+) puntos de da.o m.s por cada uno de los Pok.mon en Banca", function(k) return before(function(c, base)
		return base + tonumber(k) * #c.o.bench end) end},
	{"^Este ataque hace (%d+) puntos de da.o m.s por cada Energ.a unida al Pok.mon Activo", function(k) return before(function(c, base)
		return base + tonumber(k) * c.def.energy end) end},
	{"^Este ataque hace (%d+) puntos de da.o m.s por cada Energ.a Agua unida a este", function(k) return before(function(c, base)
		return base + tonumber(k) * c.atk.energy end) end},
	{"^Si tienes la misma cantidad de cartas en tu mano que tu rival, este ataque hace (%d+)", function(k) return before(function(c, base)
		return base + (#c.s.hand == #c.o.hand and tonumber(k) or 0) end) end},
	{"^Si te quedan m.s cartas de Premio que a tu rival, este ataque hace (%d+)", function(k) return before(function(c, base)
		return base + (#c.s.prizes > #c.o.prizes and tonumber(k) or 0) end) end},
	{"^Si has jugado una carta de Partidario de tu mano durante este turno, este ataque hace (%d+)", function(k) return before(function(c, base)
		return base + (c.s.used.supporter and tonumber(k) or 0) end) end},
	{"^Si has jugado una carta de Carisma de Giovanni .-hace (%d+)", function(k) return before(function(c, base)
		return base + (c.s.used.supporter == 161 and tonumber(k) or 0) end) end},
	{"^Si has jugado una carta de Invitaci.n de Erika .-hace (%d+)", function(k) return before(function(c, base)
		return base + (c.s.used.supporter == 160 and tonumber(k) or 0) end) end},
	{"^Si (%a+) est. en tu Banca, este ataque hace (%d+)", function(name, k) return before(function(c, base)
		for _, mon in ipairs(c.s.bench) do
			if mon:name() == name then return base + tonumber(k) end
		end
		return base end) end},
	{"^Antes de infligir da.o, puedes descartar cualquier cantidad de Herramientas .-hace (%d+)", function(k) return before(function(c, base)
		local count = 0
		for _, mon in ipairs(c.d:mons(c.me)) do
			if mon.tool then
				c.s.discard[#c.s.discard + 1] = mon.tool
				mon.tool = nil
				count = count + 1
			end
		end
		return base + tonumber(k) * count end) end},
	{"^Tu rival ense.a las cartas de su mano. Este ataque hace (%d+) puntos de da.o por cada carta de Entrenador", function(k) return before(function(c)
		local count = 0
		for _, n in ipairs(c.o.hand) do
			if tcgCards[n].trainerType then count = count + 1 end
		end
		return tonumber(k) * count end) end},
	{"^Descarta las 5 primeras cartas de tu baraja. Este ataque hace (%d+)", function(k) return before(function(c)
		local count = 0
		for _, n in ipairs(c.d:mill(c.me, 5)) do
			if tcgIsPokemon(n) and tcgCards[n].retreat == 4 then count = count + 1 end
		end
		return tonumber(k) * count end) end},
	{"^Si no tienes ninguna carta en tu mano, este ataque hace (%d+)", function(k) return {
		before = function(c, base) return base + (#c.s.hand == 0 and tonumber(k) or 0) end,
		after = function(c, done) if #c.s.hand == 0 then applyConds(c, {"psn", "par"}) end done() end} end},

	-- monedas y dano
	{"^Lanza 1 moneda. Si sale cruz, este ataque no hace nada. Si sale cara, durante el pr.ximo turno", function() return {
		before = function(c, base) if not c.d:coin(c.me) then c.failed = true return 0 end return base end,
		after = function(c, done) c.d:setFx(c.atk, "safe", true, 1) done() end} end},
	{"^Lanza 1 moneda. Si sale cruz, este Pok.mon tambi.n se hace (%d+) .-hace (%d+) puntos de da.o m.s", function(self, more) return {
		before = function(c, base)
			c.heads = c.d:coin(c.me)
			return base + (c.heads and tonumber(more) or 0)
		end,
		after = function(c, done)
			if not c.heads then
				c.d:hurt(c.atk, tonumber(self))
				c.d:say("hit", c.atk:name(), tonumber(self))
			end
			done()
		end} end},
	{"^Lanza 1 moneda hasta que salga cruz. Este ataque hace (%d+) .-Si sale cruz en el primer lanzamiento", function(k) return {
		before = function(c)
			c.heads = 0
			while c.d:coin(c.me) do c.heads = c.heads + 1 end
			return tonumber(k) * c.heads
		end,
		after = function(c, done) if c.heads == 0 then applyConds(c, {"cnf"}) end done() end} end},
	{"^Lanza 1 moneda hasta que salga cruz. Este ataque hace (%d+)", function(k) return before(function(c)
		local heads = 0
		while c.d:coin(c.me) do heads = heads + 1 end
		return tonumber(k) * heads end) end},
	{"^Lanza (%d) monedas. Este ataque hace (%d+)", function(count, k) return before(function(c) return tonumber(k) * c.d:coins(c.me, tonumber(count)) end) end},
	{"^Lanza 1 moneda. Si sale cara, este ataque hace (%d+) puntos de da.o m.s", function(k) return before(function(c, base)
		return base + (c.d:coin(c.me) and tonumber(k) or 0) end) end},

	-- protegerse
	{"^Lanza 1 moneda. Si sale cara, durante el pr.ximo turno de tu rival, se evita todo el da.o", function() return after(function(c)
		if c.d:coin(c.me) then c.d:setFx(c.atk, "nodamage", true, 1) end end) end},
	{"^Lanza 1 moneda. Si sale cara, durante el pr.ximo turno de tu rival, se evitan todo el da.o y todos", function() return after(function(c)
		if c.d:coin(c.me) then c.d:setFx(c.atk, "safe", true, 1) end end) end},
	{"^Durante el pr.ximo turno de tu rival, se evita todo el da.o infligido a este Pok.mon por ataques de Pok.mon B.sicos", function() return after(function(c)
		c.d:setFx(c.atk, "nobasic", true, 1) end) end},
	{"^Durante el pr.ximo turno de tu rival, los ataques hacen (%d+) puntos de da.o menos a este", function(k) return after(function(c)
		c.d:setFx(c.atk, "armor", tonumber(k), 1) end) end},
	{"^Durante el pr.ximo turno de tu rival, si este Pok.mon resulta da.ado", function() return after(function(c) c.d:setFx(c.atk, "reflect", true, 1) end) end},

	-- estorbar al rival
	{"^Durante el pr.ximo turno de tu rival, el Pok.mon Defensor no puede retirarse", function() return after(function(c)
		affect(c, function(mon) c.d:setFx(mon, "noretreat", true, 1) end) end) end},
	{"^Durante el pr.ximo turno de tu rival, el Pok.mon Defensor no puede atacar", function() return after(function(c)
		affect(c, function(mon) c.d:setFx(mon, "noattack", true, 1) end) end) end},
	{"^Durante el pr.ximo turno de tu rival, el Coste de Retirada", function() return after(function(c)
		affect(c, function(mon) c.d:setFx(mon, "retreatplus", 1, 1) end) end) end},
	{"^Durante el pr.ximo turno de tu rival, los ataques usados por el Pok.mon Defensor cuestan", function() return after(function(c)
		affect(c, function(mon) c.d:setFx(mon, "costplus", 1, 1) c.d:setFx(mon, "retreatplus", 1, 1) end) end) end},
	{"^Durante el pr.ximo turno de tu rival, si el Pok.mon Defensor intenta usar un ataque", function() return after(function(c)
		affect(c, function(mon) c.d:setFx(mon, "blind", true, 1) end) end) end},
	{"^Durante el pr.ximo turno de tu rival, cada vez que este lance una moneda", function() return after(function(c) c.o.tailsTurn = c.d.turnNo + 1 end) end},
	{"^Al final del pr.ximo turno de tu rival, pon (%d+) contadores", function(k) return after(function(c)
		affect(c, function(mon) c.d:setFx(mon, "delayed", 10 * tonumber(k), 1) end) end) end},
	{"^Tu rival descarta (%d) cartas de su mano", function(k) return {after = function(c, done)
		local function step(left)
			if left == 0 or #c.o.hand == 0 then return done() end
			local options = {}
			for index, n in ipairs(c.o.hand) do options[#options + 1] = {card = n, index = index, score = -(tcgCards[n].hp or 100)} end
			c.d:ask(c.op, "discard", options, false, function(option)
				c.o.discard[#c.o.discard + 1] = table.remove(c.o.hand, option.index)
				step(left - 1)
			end)
		end
		step(tonumber(k)) end} end},
	{"^Descarta la primera carta de la baraja de tu rival", function() return after(function(c) c.d:mill(c.op, 1) end) end},
	{"^Descarta las (%d) primeras cartas de la baraja de tu rival", function(k) return after(function(c) c.d:mill(c.op, tonumber(k)) end) end},
	{"^Descarta las (%d) primeras cartas de tu baraja%.$", function(k) return after(function(c) c.d:mill(c.me, tonumber(k)) end) end},
	{"^Descarta 1 Estadio en juego", function() return after(function(c)
		if c.d.stadium then
			local owner = c.d.sides[c.d.stadiumOwner]
			owner.discard[#owner.discard + 1] = c.d.stadium
			c.d.stadium = nil
		end end) end},
	{"^Elige el tipo Planta", function() return {after = function(c, done)
		-- cambia la Debilidad del rival al tipo de otro de tus Pokemon
		local options = c.d:benchOptions(c.me)
		if #options == 0 or c.d:shielded(c.def) then return done() end
		c.d:ask(c.me, "weaktype", options, false, function(option)
			c.def.weakType = option.mon:type()
			c.d:say("weaktype", c.def:name(), c.def.weakType)
			done()
		end) end} end},
	{"es un Pok.mon evolucionado, involuci.nalo", function() return after(function(c)
		if #c.def.cards > 1 then
			affect(c, function(mon)
				local top = table.remove(mon.cards)
				c.o.hand[#c.o.hand + 1] = top
				mon.n, mon.cond, mon.weakType = mon.cards[#mon.cards], {}, nil
				c.d:say("devolve", tcgCards[top].name, mon:name())
			end)
		end end) end},

	-- mover Pokemon
	{"^Mueve el Pok.mon Activo de tu rival a la Banca", function() return {after = function(c, done) gust(c, done, c.op) end} end},
	{"^Cambia 1 de los Pok.mon en Banca de tu rival", function() return {after = function(c, done) gust(c, done, c.me) end} end},
	{"^Lanza 1 moneda. Si sale cara, cambia 1 de los Pok.mon en Banca de tu rival", function() return {after = function(c, done)
		if c.d:coin(c.me) then return gust(c, done, c.me) end
		done() end} end},
	{"^Cambia este Pok.mon por uno de tus Pok.mon en Banca", function() return {after = function(c, done)
		if #c.s.bench == 0 then return done() end
		c.d:askSwitch(c.me, "switch", function() done() end, false) end} end},
	{"^Elige 1 de los Pok.mon en Banca de tu rival. Ese Pok.mon y todas", function() return {after = function(c, done)
		if #c.o.bench == 0 then return done() end
		c.d:ask(c.me, "sendback", c.d:benchOptions(c.op), false, function(option)
			c.d:say("sendback", option.mon:name())
			c.d:removeMon(c.op, option.mon, c.o.deck)
			-- quien usa el ataque tambien vuelve a la baraja, si no se queda sin Pokemon
			if #c.s.bench > 0 then
				c.d:say("sendback", c.atk:name())
				c.d:removeMon(c.me, c.atk, c.s.deck)
			end
			for _, side in ipairs({c.s, c.o}) do
				for i = #side.deck, 2, -1 do
					local j = math.random(i)
					side.deck[i], side.deck[j] = side.deck[j], side.deck[i]
				end
			end
			done()
		end) end} end},

	-- dano a otros Pokemon
	{"^Este ataque hace (%d+) puntos de da.o a cada uno de los Pok.mon de tu rival", function(k) return {after = function(c, done)
		for _, mon in ipairs(c.d:mons(c.op)) do c.d:strike(c, mon, tonumber(k), {bench = mon ~= c.o.active}) end
		if #c.s.bench == 0 then return done() end
		c.d:askSwitch(c.me, "switch", function() done() end, false) end} end},
	{"^Este ataque hace (%d+) puntos de da.o a uno de los Pok.mon de tu rival", function(k) return {after = function(c, done)
		snipe(c, tonumber(k), c.d:monOptions(c.op, nil, weakest), function() done() end) end} end},
	{"^Este ataque hace (%d+) puntos de da.o a 2 de los Pok.mon de tu rival", function(k) return {after = function(c, done)
		snipe(c, tonumber(k), c.d:monOptions(c.op, nil, weakest), function(first)
			local rest = c.d:monOptions(c.op, function(mon) return mon ~= first.mon end, weakest)
			if #rest == 0 then return done() end
			snipe(c, tonumber(k), rest, function() done() end)
		end) end} end},
	{"^Este ataque tambi.n hace (%d+) puntos de da.o a cada uno de los Pok.mon en Banca", function(k) return after(function(c)
		for _, mon in ipairs(c.o.bench) do c.d:strike(c, mon, tonumber(k), {bench = true}) end end) end},
	{"^Este ataque tambi.n hace (%d+) puntos de da.o a uno de los Pok.mon en Banca de tu rival que tenga", function(k) return {after = function(c, done)
		snipe(c, tonumber(k), c.d:monOptions(c.op, function(mon) return mon ~= c.o.active and mon.damage > 0 end, weakest), function() done() end) end} end},
	{"^Este ataque tambi.n hace (%d+) puntos de da.o a uno de los Pok.mon en Banca", function(k) return {after = function(c, done)
		snipe(c, tonumber(k), c.d:monOptions(c.op, function(mon) return mon ~= c.o.active end, weakest), function() done() end) end} end},
	{"^Este ataque tambi.n hace (%d+) puntos de da.o a 2 de los Pok.mon en Banca", function(k) return {after = function(c, done)
		snipe(c, tonumber(k), c.d:monOptions(c.op, function(mon) return mon ~= c.o.active end, weakest), function(first)
			if not first then return done() end
			snipe(c, tonumber(k), c.d:monOptions(c.op, function(mon) return mon ~= c.o.active and mon ~= first.mon end, weakest), function() done() end)
		end) end} end},
	{"^Pon (%d) contadores de da.o en los Pok.mon en Banca de tu rival", function(k) return {after = function(c, done)
		spread(c, tonumber(k), function() return c.d:monOptions(c.op, function(mon) return mon ~= c.o.active and mon:left() > 0 end, weakest) end, done) end} end},
	{"^Pon (%d) contadores de da.o en los Pok.mon de tu rival", function(k) return {after = function(c, done)
		spread(c, tonumber(k), function() return c.d:monOptions(c.op, function(mon) return mon:left() > 0 end, weakest) end, done) end} end},

	-- efectos sobre uno mismo
	{"^Este Pok.mon tambi.n se hace (%d+)", function(k) return after(function(c)
		c.d:hurt(c.atk, tonumber(k))
		c.d:say("hit", c.atk:name(), tonumber(k)) end) end},
	{"^Este Pok.mon pasa a estar Confundido", function() return after(function(c) c.d:setCond(c.atk, "cnf") end) end},
	{"^Si este Pok.mon no est. Confundido, este ataque no hace nada", function() return before(function(c, base)
		if not c.atk.cond.cnf then c.failed = true end
		return base end) end},
	{"^Si este Pok.mon ha evolucionado durante este turno, este ataque no hace nada", function() return before(function(c, base)
		if c.atk.evolved == c.d.turnNo then c.failed = true end
		return base end) end},
	{"^Durante tu pr.ximo turno, este Pok.mon no puede atacar", function() return after(function(c) c.d:setFx(c.atk, "noattack", true, 2) end) end},
	{"^Durante tu pr.ximo turno, los ataques usados por este Pok.mon hacen (%d+)", function(k) return after(function(c) c.d:setFx(c.atk, "plus", tonumber(k), 2) end) end},
	{"^Durante tu pr.ximo turno, el ataque .- hace (%d+) puntos", function(k) return after(function(c) c.d:setFx(c.atk, "plus", tonumber(k), 2) end) end},
	{"queda Fuera de Combate por el da.o de este ataque, coge 1 carta de Premio", function() return after(function(c) c.extraPrizes = 1 end) end},
	{"^El da.o de este ataque no se ve afectado por Resistencia", function() return {opts = {noresist = true}} end},
	{"^El da.o de este ataque no se ve afectado por Debilidad o Resistencia", function() return {opts = {pure = true}} end},
	{"^Este ataque se puede usar incluso si este Pok.mon est. en la Banca", function() return {} end},

	-- copiar un ataque (Mew ex)
	{"^Elige uno de los ataques del Pok.mon Activo de tu rival", function() return {after = function(c, done)
		local options = {}
		for _, attack in ipairs(c.def:card().attacks or {}) do
			-- (sin copiarse a si mismo)
			if not (attack.effect or ""):find("^Elige uno de los ataques") then
				options[#options + 1] = {card = c.def.n, text = attack.name, attack = attack, score = tonumber((attack.damage or ""):match("%d+")) or 0}
			end
		end
		c.d:ask(c.me, "copy", options, false, function(option)
			if not option then return done() end
			c.d:say("attack", c.atk:name(), option.attack.name)
			c.d:runAttack(c, option.attack, done)
		end) end} end},

	-- estados del rival
	{"^Si el Pok.mon Activo de tu rival est. Dormido, queda Fuera de Combate", function() return after(function(c)
		if c.def.cond.slp then
			affect(c, function(mon)
				mon.damage = math.max(mon.damage, mon:hp())
				mon.byAttack = c.atk
			end)
		end end) end},
	{"^Ambos Pok.mon Activos pasan a estar Dormidos", function() return after(function(c)
		applyConds(c, {"slp"})
		c.d:setCond(c.atk, "slp") end) end},
	{"pasa a estar Confundido. Durante el pr.ximo turno de tu rival, este no puede jugar ninguna carta de Objeto", function() return after(function(c)
		applyConds(c, {"cnf"})
		c.o.noItems = c.d.turnNo + 1 end) end},
	{"^Lanza 1 moneda. Si sale cara, el Pok.mon Activo de tu rival pasa a estar (.+)$", function(rest)
		local conds = condsIn(rest)
		return after(function(c) if c.d:coin(c.me) then applyConds(c, conds) end end) end},
	{"^El Pok.mon Activo de tu rival pasa a estar (.+)$", function(rest)
		local conds = condsIn(rest)
		return after(function(c) applyConds(c, conds) end) end},
}

local known = {}

-- efecto de un texto de ataque; nil si no tiene. El segundo valor es el patron (para las pruebas)
function tcgAttackEffect(text)
	if not text or text == "" then return nil end
	if known[text] == nil then
		known[text] = false
		for _, entry in ipairs(EFFECTS) do
			local found = {text:find(entry[1])}
			if found[1] then
				local captures = {}
				for i = 3, #found do captures[#captures + 1] = found[i] end
				known[text] = {entry[2](unpack(captures)), entry[1]}
				break
			end
		end
		if not known[text] then print("WARNING! TCG: efecto sin programar: " .. text) end
	end
	if not known[text] then return nil end
	return known[text][1], known[text][2]
end

-- ===================== Habilidades que se usan (numero de la carta normal) =====================
-- can(d, i, mon): si ahora sirve de algo; active: solo en el puesto activo; bot: la usa el rival de practica
-- Ambar Viejo, Proteccion Ambar: las habilidades del rival no le hacen nada
local function notAmber(mon) return mon:base() ~= 154 end

tcgAbilities = {
	[3] = {active = true, bot = true, -- Venusaur ex: curar 60
		can = function(d, i) for _, mon in ipairs(d:mons(i)) do if mon.damage > 0 then return true end end return false end,
		use = function(d, i)
			d:ask(i, "heal", d:monOptions(i, function(mon) return mon.damage > 0 end, function(mon) return mon.damage end), false, function(option)
				d:say("heal", option.mon:name(), option.mon:heal(60))
			end)
		end},
	[41] = {active = true, -- Zubat: ver la mano rival
		can = function(d, i) return #d.sides[3 - i].hand > 0 end,
		use = function(d, i)
			local options = {}
			for _, n in ipairs(d.sides[3 - i].hand) do options[#options + 1] = {card = n} end
			d:ask(i, "seehand", options, true, function() end)
		end},
	[53] = {bot = true, -- Persian: buscar Carisma de Giovanni
		can = function(d, i) return #d.sides[i].deck > 0 end,
		use = function(d, i) d:search(i, 1, "searchhand", function(n) return tcgBase(n) == 161 end, function(n) d:toHand(i, n) end, function() end) end},
	[85] = { -- Dodrio: 10 de dano por 1 carta
		can = function(d, i, mon) return mon:left() > 10 and #d.sides[i].deck > 0 end,
		use = function(d, i, mon)
			d:hurt(mon, 10)
			d:draw(i, 1)
			d:say("draw", d.sides[i].name, 1)
		end},
	[121] = { -- Starmie: 20 a un rival y se descarta
		can = function(d, i) return #d:mons(i) > 1 and #d:monOptions(3 - i, notAmber) > 0 end,
		use = function(d, i, mon)
			d:ask(i, "target", d:monOptions(3 - i, notAmber, weakest), false, function(option)
				d:hurt(option.mon, 20)
				d:say("hit", option.mon:name(), 20)
				d:removeMon(i, mon)
				d:checkKo(function() end)
			end)
		end},
	[132] = {active = true, bot = true, -- Ditto: en tu primer turno, se cambia por un Basico de la baraja
		can = function(d, i) return d.sides[i].turns == 1 end,
		use = function(d, i, mon)
			d:search(i, 1, "ditto", function(n) return tcgIsBasic(n) and tcgBase(n) ~= 132 end, function(n)
				local side = d.sides[i]
				for _, old in ipairs(mon.cards) do side.discard[#side.discard + 1] = old end
				mon.cards, mon.n = {n}, n
				d:say("bench", side.name, tcgCards[n].name)
			end, function() end)
		end},
	[143] = {bot = true, -- Snorlax: recuperar Restos
		can = function(d, i)
			if d:inPlay(3 - i, 27) then return false end -- Sandshrew, Pantalla de Arena
			for _, n in ipairs(d.sides[i].discard) do if tcgBase(n) == 163 then return true end end
			return false
		end,
		use = function(d, i)
			local side, left = d.sides[i], 2
			for index = #side.discard, 1, -1 do
				if left > 0 and tcgBase(side.discard[index]) == 163 then
					d:toHand(i, table.remove(side.discard, index))
					left = left - 1
				end
			end
		end},
	[151] = {bot = true, -- Mew ex: robar hasta tener 3
		can = function(d, i) return #d.sides[i].hand < 3 and #d.sides[i].deck > 0 end,
		use = function(d, i) d:say("draw", d.sides[i].name, d:draw(i, 3 - #d.sides[i].hand)) end},
}

-- al evolucionar jugando la carta
tcgOnEvolve = {
	[44] = function(d, _, mon) d:addEnergy(mon, 1) end,  -- Gloom
	[45] = function(d, _, mon) d:addEnergy(mon, 2) end,  -- Vileplume
	[93] = function(d, i)                                 -- Haunter: devuelve al rival un Partidario de sus descartes
		local rival, options = d:other(i), {}
		if d.bots[i] then
			-- al servidor solo le interesa si tiene a Gengar en la mano
			local gengar = false
			for _, n in ipairs(d.sides[i].hand) do gengar = gengar or tcgBase(n) == 94 end
			if not gengar then return end
		end
		for index, n in ipairs(rival.discard) do
			if tcgCards[n].trainerType == "Partidario" then options[#options + 1] = {card = n, index = index} end
		end
		d:ask(i, "giveback", options, true, function(option)
			if option then d:toHand(rival.i, table.remove(rival.discard, option.index)) end
		end)
	end,
	[97] = function(d, i)                                 -- Hypno: duerme al rival
		local rival = d:other(i).active
		if rival then d:setCond(rival, "slp") end
	end,
	[130] = function(d, i) d:mill(i, 5) end,              -- Gyarados
}

-- ===================== Entrenadores =====================
-- can: si ahora sirve de algo; bot: si el rival de practica lo jugaria
tcgTrainers = {
	[156] = { -- Transferencia de Bill: los Pokemon de las 8 primeras
		can = function(_, _, side) return #side.deck > 0 end,
		use = function(d, i, side)
			local rest, count = {}, 0
			for _ = 1, math.min(8, #side.deck) do
				local n = table.remove(side.deck)
				if tcgIsPokemon(n) then
					side.hand[#side.hand + 1] = n
					count = count + 1
				else
					rest[#rest + 1] = n
				end
			end
			for _, n in ipairs(rest) do side.deck[#side.deck + 1] = n end
			for index = #side.deck, 2, -1 do
				local j = math.random(index)
				side.deck[index], side.deck[j] = side.deck[j], side.deck[index]
			end
			d:say("draw", side.name, count)
		end,
		bot = function(_, _, side) return #side.deck > 9 end},
	[158] = { -- Ayuda de Dalia
		can = function(_, _, side) return #side.deck > 0 end,
		use = function(d, i, side) d:say("draw", side.name, d:draw(i, 2)) end,
		bot = function(_, _, side) return #side.deck > 4 end},
	[159] = { -- Pegatinas de Energia
		can = function(_, _, side) return #side.bench > 0 end,
		use = function(d, i)
			if d:coin(i) then
				d:ask(i, "energy", d:benchOptions(i), false, function(option) d:addEnergy(option.mon, 1) end)
			end
		end},
	[160] = { -- Invitacion de Erika: un Basico de la mano rival entra como activo
		can = function(_, _, _, rival) return #rival.bench < TCG_BENCH and #rival.hand > 0 end,
		use = function(d, i, _, rival)
			local options = {}
			for index, n in ipairs(rival.hand) do
				if tcgIsBasic(n) then options[#options + 1] = {card = n, index = index, score = 500 - tcgCards[n].hp} end
			end
			d:ask(i, "rivalhand", options, false, function(option)
				if not option then return d:say("nothing") end
				table.remove(rival.hand, option.index)
				local mon = d:benchCard(rival.i, option.card)
				d:switch(rival.i, mon)
			end)
		end},
	[161] = { -- Carisma de Giovanni
		can = function(_, _, _, rival) return rival.active ~= nil and rival.active.energy > 0 end,
		use = function(d, _, side, rival)
			if d:loseEnergy(rival.active, 1) > 0 then d:addEnergy(side.active, 1) end
		end},
	[162] = { -- Agarrador Mecanico: un Pokemon de la mano rival, al fondo de su baraja
		can = function(_, _, _, rival) return #rival.hand > 0 end,
		use = function(d, i, _, rival)
			local options = {}
			for index, n in ipairs(rival.hand) do
				if tcgIsPokemon(n) then options[#options + 1] = {card = n, index = index, score = tcgCards[n].hp} end
			end
			d:ask(i, "rivalhand", options, false, function(option)
				if not option then return d:say("nothing") end
				table.insert(rival.deck, 1, table.remove(rival.hand, option.index))
				d:say("sendback", tcgCards[option.card].name)
			end)
		end},
	[206] = { -- Cambio
		can = function(_, _, side) return #side.bench > 0 end,
		use = function(d, i) d:askSwitch(i, "switch", function() end, false) end,
		bot = function(_, _, side) return side.active.energy == 0 and side.bench[1] ~= nil and side.bench[1].energy > 0 end},
}
