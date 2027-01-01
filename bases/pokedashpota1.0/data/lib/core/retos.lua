-- Retos de grupo: un legendario en su propia sala, para un equipo (Mario, 31/12: los legendarios solo salen en
-- misiones y retos). Articuno es el modelo: para otro, su entrada en retoList, su sala y entrada en
-- retos_datos.lua, su actionid en movements.xml, su npc y su nombre en RAID_BOSSES (raidbosses.lua).
--
-- * Cada uno tiene su altar en un sitio dificil de alcanzar (cueva, volcan, cima...), nunca en una ciudad (Mario, 31/12).
--   Al pisar la runa sale una ventana con el nivel, el equipo recomendado y el premio (cliente: modules/game_retos).
-- * Desde el primero que entra hay un rato para que lleguen los demas y luego se cierra.
-- * Fases: escudo con guardianes al bajar de cada marca de shieldAt; hay que vencerlos para poder seguir haciendole dano.
-- * Circulos: salen bajo un entrenador; al estallar, dana al Pokemon de quien siga dentro. Con "burn" (Moltres), el
--   suelo sigue ardiendo un rato y hay que pelear en otro sitio.
-- * Gran ventisca (desde blizzard.from): se enciende uno de los cuatro objetos de las esquinas y hay que ponerse a su lado.
--   Con "invert" (Zapdos) es al reves: se encienden tres y hay que ir al que sigue apagado.
-- * circle.kind: "cross" (Raikou) cae en toda la fila y la columna del entrenador; "nova" (Entei) estalla alrededor del
--   legendario; "wave" (Suicune) es una ola que cruza la sala y deja libre una franja marcada (Lugia, dos seguidas: "waves").
--   "mind" (Mewtwo): unas veces hay que alejarse de el y otras pegarse; "board" (Mew): media sala, a cuadros; "seeds" (Celebi):
--   semillas por donde vas pasando; "rain" (Ho-Oh): muchos circulos a la vez.
-- * "text": sus frases propias, "reto.<frase>.<text>" en data/lang/retos.lua; sin el, las de Articuno.
-- * Cuenta donde esta el ENTRENADOR, porque es lo que el jugador mueve.
-- * Premio una vez por semana a todos los que sigan dentro al ganar.
-- * Carta: su carta comun, segura la primera vez para todos los que ganen; ademas, siempre, una probabilidad baja de
--   las especiales (tcgOnRetoWin, tcgcards.lua).
-- Dano y escudo: creaturescripts/scripts/monsterhealthchange.lua. Muerte: corpselevel.lua. Portales: movements/scripts/reto.lua

retoSettings = {
	exitActionId = 47150,
	maxPlayers = 6,
	gather = 40,            -- segundos para que entre el resto
	duration = 20 * 60,     -- tiempo maximo de la pelea
	lootTime = 60,          -- segundos dentro despues de ganar
	tick = 500,
	opcode = 103,           -- ventana de entrada en el cliente
}

retoList = {
	{
		id = "articuno", name = "Articuno", entryActionId = 47151, level = 100,
		health = 350000, healthPerPlayer = 250000, -- vida: lo fijo mas esto por cada jugador
		damage = 0.35, rageAt = 0.15, rageDamage = 0.5, -- multiplica su dano (con 1.0, un Arcanine de nivel 115 caia en 9 s)
		guards = {"Cloyster", "Dewgong", "Jynx", "Lapras"}, guardsBase = 2, guardHealth = 3, -- guardianes: 2 + uno por jugador, con el triple de vida
		shieldAt = {0.70, 0.35},
		circle = {every = 14, delay = 2500, part = 0.35},             -- parte de la vida que quita
		blizzard = {from = 0.35, every = 28, delay = 8000, part = 0.70, near = 2},
		effect = 53, combat = COMBAT_ICEDAMAGE,
		brazierOff = 9779, brazierOn = 9440,
		prize = {money = 150000, item = "ice stone", count = 10, runes = 3},
	},
	{
		id = "zapdos", name = "Zapdos", entryActionId = 47152, level = 100, text = "zapdos",
		health = 385000, healthPerPlayer = 275000,
		damage = 0.27, rageAt = 0.15, rageDamage = 0.38, -- pega mas que Articuno de base (375 contra 285)
		guards = {"Electabuzz", "Raichu", "Jolteon", "Magneton"}, guardsBase = 2, guardHealth = 3,
		shieldAt = {0.70, 0.35},
		circle = {every = 11, delay = 2000, part = 0.30, mark = CONST_ME_LOSEENERGY}, -- mas seguidos y mas rapidos
		blizzard = {from = 0.35, every = 28, delay = 8000, part = 0.70, near = 2, invert = true, safe = CONST_ME_MAGIC_GREEN},
		effect = 772, combat = COMBAT_ELECTRICDAMAGE,
		brazierOff = 12171, brazierOn = 11811,
		prize = {money = 150000, item = "thunder stone", count = 10, runes = 3},
	},
	{
		id = "moltres", name = "Moltres", entryActionId = 47153, level = 100, text = "moltres",
		health = 400000, healthPerPlayer = 290000,
		damage = 0.27, rageAt = 0.15, rageDamage = 0.38,
		guards = {"Rapidash", "Magmar", "Arcanine", "Ninetales"}, guardsBase = 2, guardHealth = 3,
		shieldAt = {0.70, 0.35},
		circle = {every = 16, delay = 2500, part = 0.30, mark = CONST_ME_HITBYFIRE, burn = {seconds = 8, part = 0.06}}, -- burn: parte por segundo
		blizzard = {from = 0.35, every = 28, delay = 8000, part = 0.70, near = 2, safe = CONST_ME_MAGIC_BLUE},
		effect = 379, combat = COMBAT_FIREDAMAGE,
		brazierOff = 26124, brazierOn = 1378,
		prize = {money = 150000, item = "fire stone", count = 10, runes = 3},
	},
	-- los tres de Johto: mas nivel, mas premio y, en vez del circulo, cada uno su ataque ("kind")
	{
		id = "raikou", name = "Raikou", entryActionId = 47154, level = 130, text = "raikou",
		health = 560000, healthPerPlayer = 400000,
		damage = 0.35, rageAt = 0.15, rageDamage = 0.48,
		guards = {"Ampharos", "Lanturn", "Jolteon", "Magneton"}, guardsBase = 2, guardHealth = 3,
		shieldAt = {0.70, 0.35},
		circle = {kind = "cross", every = 11, delay = 2000, part = 0.30, mark = CONST_ME_LOSEENERGY},
		blizzard = {from = 0.35, every = 28, delay = 8000, part = 0.70, near = 2, safe = CONST_ME_MAGIC_GREEN},
		effect = 772, combat = COMBAT_ELECTRICDAMAGE,
		brazierOff = 12171, brazierOn = 11811,
		prize = {money = 250000, item = "thunder stone", count = 15, runes = 4},
	},
	{
		id = "entei", name = "Entei", entryActionId = 47155, level = 130, text = "entei",
		health = 700000, healthPerPlayer = 500000,
		damage = 0.42, rageAt = 0.15, rageDamage = 0.58,
		guards = {"Houndoom", "Typhlosion", "Magmar", "Arcanine"}, guardsBase = 2, guardHealth = 3,
		shieldAt = {0.70, 0.35},
		circle = {kind = "nova", radius = 3, every = 13, delay = 3000, part = 0.40, mark = CONST_ME_HITBYFIRE},
		blizzard = {from = 0.35, every = 28, delay = 8000, part = 0.70, near = 2, safe = CONST_ME_MAGIC_BLUE},
		effect = 379, combat = COMBAT_FIREDAMAGE,
		brazierOff = 26124, brazierOn = 14789,
		prize = {money = 250000, item = "fire stone", count = 15, runes = 4},
	},
	{
		id = "suicune", name = "Suicune", entryActionId = 47156, level = 130, text = "suicune",
		health = 600000, healthPerPlayer = 430000,
		damage = 0.45, rageAt = 0.15, rageDamage = 0.62,
		guards = {"Feraligatr", "Quagsire", "Vaporeon", "Lapras"}, guardsBase = 2, guardHealth = 3,
		shieldAt = {0.70, 0.35},
		circle = {kind = "wave", every = 17, delay = 5000, part = 0.40, mark = CONST_ME_MAGIC_GREEN, step = 150},
		blizzard = {from = 0.35, every = 28, delay = 8000, part = 0.70, near = 2, safe = CONST_ME_MAGIC_BLUE},
		effect = 461, combat = COMBAT_WATERDAMAGE,
		brazierOff = 1378, brazierOn = 8634,
		prize = {money = 250000, item = "water stone", count = 15, runes = 4},
	},
	-- Mew, de la Liga de Kanto; Celebi, de Johto; y los tres mayores, para despues
	{
		id = "mew", name = "Mew", entryActionId = 47158, level = 100, text = "mew",
		health = 370000, healthPerPlayer = 265000,
		damage = 0.33, rageAt = 0.15, rageDamage = 0.46,
		guards = {"Clefable", "Wigglytuff", "Girafarig", "Hypno"}, guardsBase = 2, guardHealth = 3,
		shieldAt = {0.70, 0.35},
		circle = {kind = "board", every = 13, delay = 3000, part = 0.35, mark = CONST_ME_MAGIC_RED},
		blizzard = {from = 0.35, every = 28, delay = 8000, part = 0.70, near = 2, safe = CONST_ME_MAGIC_BLUE},
		effect = 421, combat = COMBAT_PSYCHICDAMAGE,
		brazierOff = 26123, brazierOn = 8633,
		prize = {money = 150000, item = "enigma stone", count = 10, runes = 3},
	},
	{
		id = "celebi", name = "Celebi", entryActionId = 47159, level = 130, text = "celebi",
		health = 560000, healthPerPlayer = 400000,
		damage = 0.40, rageAt = 0.15, rageDamage = 0.55,
		guards = {"Meganium", "Bellossom", "Vileplume", "Victreebel"}, guardsBase = 2, guardHealth = 3,
		shieldAt = {0.70, 0.35},
		circle = {kind = "seeds", count = 6, every = 18, delay = 2000, part = 0.25, mark = CONST_ME_MAGIC_GREEN, length = 6},
		blizzard = {from = 0.35, every = 28, delay = 8000, part = 0.70, near = 2, safe = CONST_ME_MAGIC_BLUE},
		effect = 488, combat = COMBAT_GRASSDAMAGE,
		brazierOff = 2767, brazierOn = 12173,
		prize = {money = 250000, item = "leaf stone", count = 15, runes = 4},
	},
	{
		id = "mewtwo", name = "Mewtwo", entryActionId = 47157, level = 150, text = "mewtwo",
		health = 825000, healthPerPlayer = 590000,
		damage = 0.30, rageAt = 0.15, rageDamage = 0.42,
		guards = {"Alakazam", "Hypno", "Gengar", "Slowking"}, guardsBase = 2, guardHealth = 3,
		shieldAt = {0.70, 0.35},
		circle = {kind = "mind", radius = 3, every = 13, delay = 3500, part = 0.45, mark = CONST_ME_MAGIC_RED, safe = CONST_ME_MAGIC_GREEN},
		blizzard = {from = 0.35, every = 26, delay = 8000, part = 0.75, near = 2, safe = CONST_ME_MAGIC_BLUE},
		effect = 253, combat = COMBAT_PSYCHICDAMAGE,
		brazierOff = 8635, brazierOn = 8633,
		prize = {money = 375000, item = "enigma stone", count = 20, runes = 5},
	},
	{
		id = "lugia", name = "Lugia", entryActionId = 47160, level = 150, text = "lugia",
		health = 750000, healthPerPlayer = 540000,
		damage = 0.42, rageAt = 0.15, rageDamage = 0.58,
		guards = {"Slowking", "Starmie", "Dewgong", "Lapras"}, guardsBase = 2, guardHealth = 3,
		shieldAt = {0.70, 0.35},
		circle = {kind = "wave", waves = 2, every = 27, delay = 5000, part = 0.40, mark = CONST_ME_MAGIC_GREEN, step = 150, length = 15},
		blizzard = {from = 0.35, every = 30, delay = 8000, part = 0.75, near = 2, safe = CONST_ME_HITBYFIRE},
		effect = 461, combat = COMBAT_WATERDAMAGE,
		brazierOff = 1378, brazierOn = 26124,
		prize = {money = 375000, item = "water stone", count = 20, runes = 5},
	},
	{
		id = "hooh", name = "Ho-oh", entryActionId = 47161, level = 150, text = "hooh",
		health = 750000, healthPerPlayer = 540000,
		damage = 0.40, rageAt = 0.15, rageDamage = 0.55,
		guards = {"Charizard", "Typhlosion", "Ninetales", "Pidgeot"}, guardsBase = 2, guardHealth = 3,
		shieldAt = {0.70, 0.35},
		circle = {kind = "rain", count = 14, every = 13, delay = 3000, part = 0.40, mark = CONST_ME_HITBYFIRE},
		blizzard = {from = 0.35, every = 28, delay = 8000, part = 0.75, near = 2, safe = CONST_ME_MAGIC_BLUE},
		effect = 379, combat = COMBAT_FIREDAMAGE,
		brazierOff = 14789, brazierOn = 8634,
		prize = {money = 375000, item = "fire stone", count = 20, runes = 5},
	},
}

local STORAGE_X, STORAGE_Y, STORAGE_Z = 5200011, 5200012, 5200013
local STORAGE_WEEK = 5200020 -- + numero del reto: semana del ultimo premio

retoState = retoState or {} -- [id] = {phase = "gather"|"fight"|"won", members = {[nombre] = guid}, ...}
local strikeVictim = nil    -- a quien le cae ahora mismo un ataque del reto (su dano no pasa por la formula)
local shielded = {}         -- [id de criatura] = true mientras tiene escudo

for index, reto in ipairs(retoList) do
	local site = RETO_SITES[reto.id]
	local stele = site.stele
	site.rune = Position(stele.x, stele.y + 2, stele.z)
	site.front = Position(stele.x, stele.y + 3, stele.z)
	reto.index, reto.room, reto.site = index, RETO_ROOMS[reto.id], site
end

function isRetoStrike(creature)
	return strikeVictim ~= nil and creature:getId() == strikeVictim
end

-- el legendario de un reto (tambien recien vencido): su carta la da el reto, no el cadaver
function isRetoBoss(creature)
	for _, state in pairs(retoState) do
		if state.boss == creature:getId() then
			return true
		end
	end
	return false
end

function isRetoShielded(creature)
	return shielded[creature:getId()] == true
end

local function inRoom(reto, position)
	local box = reto.room.box
	return position.z == reto.room.z and position.x >= box[1] and position.x <= box[3]
		and position.y >= box[2] and position.y <= box[4]
end

local function creaturesIn(reto)
	local box = reto.room.box
	local center = Position(math.floor((box[1] + box[3]) / 2), math.floor((box[2] + box[4]) / 2), reto.room.z)
	local rx, ry = math.ceil((box[3] - box[1]) / 2) + 1, math.ceil((box[4] - box[2]) / 2) + 1
	return Game.getSpectators(center, false, false, rx, rx, ry, ry)
end

local function membersOf(reto, state)
	local list = {}
	for name, guid in pairs(state.members) do
		local player = Player(name)
		if player and player:getGuid() == guid and inRoom(reto, player:getPosition()) then
			list[#list + 1] = player
		end
	end
	return list
end

local function tell(players, key, ...)
	for _, player in ipairs(players) do
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, key, ...))
	end
end

-- la frase propia del reto, si la tiene
local function key(reto, name)
	return reto.text and "reto." .. name .. "." .. reto.text or "reto." .. name
end

local function sendOut(player)
	if hasSummons(player) then
		doRemoveSummon(player:getId())
	end
	local x, y, z = player:getStorageValue(STORAGE_X), player:getStorageValue(STORAGE_Y), player:getStorageValue(STORAGE_Z)
	player:teleportTo(x > 0 and Position(x, y, z) or player:getTown():getTemplePosition())
	player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
end

local function setBrazier(reto, index, on)
	local spot = reto.room.braziers[index]
	local tile = Tile(Position(spot[1], spot[2], reto.room.z))
	local from, to = on and reto.brazierOff or reto.brazierOn, on and reto.brazierOn or reto.brazierOff
	local item = tile and tile:getItemById(from)
	if item then
		item:transform(to)
	end
end

local function removeWild(reto)
	for _, creature in ipairs(creaturesIn(reto)) do
		if creature:isMonster() and not creature:getMaster() and inRoom(reto, creature:getPosition()) then
			shielded[creature:getId()] = nil
			gymSummonDamage[creature:getId()] = nil
			creature:remove()
		end
	end
end

-- termina el reto: fuera los que queden y la sala como al principio
local function finish(reto, key, ...)
	local state = retoState[reto.id]
	if not state then
		return
	end
	local players = membersOf(reto, state)
	retoState[reto.id] = nil
	if state.boss then
		shielded[state.boss] = nil
		gymSummonDamage[state.boss] = nil
	end
	for _, player in ipairs(players) do
		sendOut(player)
	end
	if key then
		tell(players, key, ...)
	end
	removeWild(reto)
	for index = 1, #reto.room.braziers do
		setBrazier(reto, index, false)
	end
end

local function week()
	return math.floor((os.time() + 3 * 86400) / (7 * 86400)) -- cambia los lunes
end

-- true si ha ganado alguna vez ese reto (la sala de los cristales: movements/scripts/legendary_tile.lua)
function retoHasWon(player, id)
	for _, reto in ipairs(retoList) do
		if reto.id == id then
			return player:getStorageValue(STORAGE_WEEK + reto.index) > 0
		end
	end
	return false
end

local function reward(reto, player)
	local storage = STORAGE_WEEK + reto.index
	if player:getStorageValue(storage) == week() then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "reto.won_again", reto.name))
		return
	end
	player:setStorageValue(storage, week())
	local prize = reto.prize
	player:addMoney(prize.money)
	player:addItem(ItemType(prize.item):getId(), prize.count)
	player:addItem(RUNE_BLANK_ID, prize.runes)
	player:addItem(RUNE_FRAGMENT_ID, prize.runes * RUNE_CRAFT_FRAGMENTS)
	player:getPosition():sendMagicEffect(CONST_ME_FIREWORK_YELLOW)
	-- un poco despues: si no, lo tapa el aviso del botin o el de la carta
	addEvent(function(playerId)
		local winner = Player(playerId)
		if winner then
			winner:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(winner, "reto.won", reto.name, prize.money, prize.count,
				T(winner, "den.stone." .. prize.item), prize.runes))
		end
	end, 4000, player:getId())
end

-- golpe del reto a quien esta en mal sitio: a su Pokemon o, si no tiene, a el (la mitad)
local function strike(reto, state, player, part)
	local summon = player:getSummons()[1]
	local victim = summon or player
	local damage = math.max(1, math.floor(victim:getMaxHealth() * part * (summon and 1 or 0.5)))
	strikeVictim = victim:getId()
	doTargetCombatHealth(state.boss, victim:getId(), reto.combat, -damage, -damage, reto.effect)
	strikeVictim = nil
end

local function alive(reto, state)
	return retoState[reto.id] == state and state.phase == "fight" and Monster(state.boss) ~= nil
end

local function circleTiles(center, radius, call)
	for x = center.x - radius, center.x + radius do
		for y = center.y - radius, center.y + radius do
			local position = Position(x, y, center.z)
			local tile = Tile(position)
			if tile and tile:getGround() and not tile:hasFlag(TILESTATE_BLOCKSOLID) then
				call(position)
			end
		end
	end
end

-- el suelo sigue ardiendo donde estallo el circulo
local function burnGround(reto, state, center, left)
	if left <= 0 or not alive(reto, state) then
		return
	end
	circleTiles(center, 1, function(position) position:sendMagicEffect(reto.circle.mark) end)
	for _, player in ipairs(membersOf(reto, state)) do
		local position = player:getPosition()
		if math.max(math.abs(position.x - center.x), math.abs(position.y - center.y)) <= 1 then
			strike(reto, state, player, reto.circle.burn.part)
		end
	end
	addEvent(burnGround, 1000, reto, state, center, left - 1)
end

-- marca las casillas que "call" recorre y, al acabar el aviso, golpea a quien siga en ellas
local function castShape(reto, state, tiles, hits)
	local function mark(left)
		if not alive(reto, state) then
			return
		end
		if left > 0 then
			tiles(function(position) position:sendMagicEffect(reto.circle.mark) end)
			addEvent(mark, 500, left - 500)
			return
		end
		tiles(function(position) position:sendMagicEffect(reto.effect) end)
		for _, player in ipairs(membersOf(reto, state)) do
			if hits(player:getPosition()) then
				strike(reto, state, player, reto.circle.part)
			end
		end
	end
	mark(reto.circle.delay)
end

local function castCross(reto, state, players)
	local box = reto.room.box
	for i = 1, math.ceil(#players / 2) do
		local j = math.random(i, #players)
		players[i], players[j] = players[j], players[i]
		local center = players[i]:getPosition()
		players[i]:sendTextMessage(MESSAGE_STATUS_WARNING, T(players[i], key(reto, "circle")))
		castShape(reto, state, function(call)
			for x = box[1], box[3] do
				circleTiles(Position(x, center.y, center.z), 0, call)
			end
			for y = box[2], box[4] do
				if y ~= center.y then
					circleTiles(Position(center.x, y, center.z), 0, call)
				end
			end
		end, function(position)
			return position.x == center.x or position.y == center.y
		end)
	end
end

local function castNova(reto, state, players)
	local center = Monster(state.boss):getPosition()
	for _, player in ipairs(players) do
		player:sendTextMessage(MESSAGE_STATUS_WARNING, T(player, key(reto, "circle"), reto.name))
	end
	castShape(reto, state, function(call)
		circleTiles(center, reto.circle.radius, call)
	end, function(position)
		return math.max(math.abs(position.x - center.x), math.abs(position.y - center.y)) <= reto.circle.radius
	end)
end

-- la ola entra por un lado y cruza la sala columna a columna; se salva quien este en la franja (tres filas)
-- con circle.waves vienen varias seguidas, cada una con su franja lejos de la anterior
local castWave
castWave = function(reto, state, players, number, before)
	local box, z = reto.room.box, reto.room.z
	number = number or 1
	local safe
	repeat
		safe = math.random(reto.room.center[2] - 3, reto.room.center[2] + 3)
	until not before or math.abs(safe - before) >= 3
	local fromLeft = math.random(2) == 1
	for _, player in ipairs(players) do
		-- la franja puede quedar fuera de la vista: se dice hacia donde esta
		local y = player:getPosition().y
		local where = y > safe + 1 and "up" or y < safe - 1 and "down" or "here"
		player:sendTextMessage(MESSAGE_STATUS_WARNING, T(player, key(reto, fromLeft and "circle_left" or "circle_right"), T(player, "reto.strip_" .. where)))
	end
	local function sweep(step)
		if not alive(reto, state) then
			return
		elseif step > box[3] - box[1] then
			if number < (reto.circle.waves or 1) then
				castWave(reto, state, membersOf(reto, state), number + 1, safe)
			end
			return
		end
		local x = fromLeft and box[1] + step or box[3] - step
		for y = box[2], box[4] do
			if math.abs(y - safe) > 1 then
				circleTiles(Position(x, y, z), 0, function(position) position:sendMagicEffect(reto.effect) end)
			end
		end
		for _, player in ipairs(membersOf(reto, state)) do
			local position = player:getPosition()
			if position.x == x and math.abs(position.y - safe) > 1 then
				strike(reto, state, player, reto.circle.part)
			end
		end
		addEvent(sweep, reto.circle.step, step + 1)
	end
	local function mark(left)
		if not alive(reto, state) then
			return
		end
		if left <= 0 then
			sweep(0)
			return
		end
		for x = box[1], box[3] do
			for y = safe - 1, safe + 1 do
				circleTiles(Position(x, y, z), 0, function(position) position:sendMagicEffect(reto.circle.mark) end)
			end
		end
		addEvent(mark, 1000, left - 1000)
	end
	mark(reto.circle.delay)
end

local function warn(players, text, ...)
	for _, player in ipairs(players) do
		player:sendTextMessage(MESSAGE_STATUS_WARNING, T(player, text, ...))
	end
end

-- Mewtwo: o hay que alejarse de el o hay que pegarse a el (lo rojo es peligro; lo verde, el sitio seguro)
local function castMind(reto, state, players)
	local center, radius = Monster(state.boss):getPosition(), reto.circle.radius
	local far = math.random(2) == 1
	warn(players, key(reto, far and "circle_far" or "circle_near"), reto.name)
	local function near(position)
		return math.max(math.abs(position.x - center.x), math.abs(position.y - center.y)) <= radius
	end
	local function mark(left)
		if not alive(reto, state) then
			return
		end
		if left > 0 then
			circleTiles(center, radius, function(position) position:sendMagicEffect(far and reto.circle.mark or reto.circle.safe) end)
			addEvent(mark, 500, left - 500)
			return
		end
		if far then
			circleTiles(center, radius, function(position) position:sendMagicEffect(reto.effect) end)
		else
			for _, player in ipairs(membersOf(reto, state)) do
				if not near(player:getPosition()) then
					circleTiles(player:getPosition(), 1, function(position) position:sendMagicEffect(reto.effect) end)
				end
			end
		end
		for _, player in ipairs(membersOf(reto, state)) do
			if near(player:getPosition()) == far then
				strike(reto, state, player, reto.circle.part)
			end
		end
	end
	mark(reto.circle.delay)
end

-- Mew: la sala es un tablero de cuadros de 2x2 y estallan los de un color
local function castBoard(reto, state, players)
	local box, z = reto.room.box, reto.room.z
	local parity = math.random(0, 1)
	local function hit(position)
		return (math.floor((position.x - box[1]) / 2) + math.floor((position.y - box[2]) / 2)) % 2 == parity
	end
	warn(players, key(reto, "circle"))
	castShape(reto, state, function(call)
		for x = box[1], box[3] do
			for y = box[2], box[4] do
				local position = Position(x, y, z)
				if hit(position) then
					circleTiles(position, 0, call)
				end
			end
		end
	end, hit)
end

-- circulos de radio 1 en "spots": a quien este en alguno le cae un solo golpe
local function castSpots(reto, state, spots)
	castShape(reto, state, function(call)
		for _, spot in ipairs(spots) do
			circleTiles(spot, 1, call)
		end
	end, function(position)
		for _, spot in ipairs(spots) do
			if math.max(math.abs(position.x - spot.x), math.abs(position.y - spot.y)) <= 1 then
				return true
			end
		end
		return false
	end)
end

-- Celebi: durante unos segundos deja una semilla donde esta cada uno, que estalla poco despues
local function castSeeds(reto, state, players)
	warn(players, key(reto, "circle"))
	local function sow(left)
		if left <= 0 or not alive(reto, state) then
			return
		end
		local spots = {}
		for _, player in ipairs(membersOf(reto, state)) do
			spots[#spots + 1] = player:getPosition()
		end
		castSpots(reto, state, spots)
		addEvent(sow, 1000, left - 1)
	end
	sow(reto.circle.count)
end

-- Ho-Oh: una lluvia de circulos por toda la sala; uno, seguro, bajo la mitad del equipo
local function castRain(reto, state, players)
	warn(players, key(reto, "circle"))
	local box, spots = reto.room.box, {}
	for i = 1, reto.circle.count do
		spots[i] = Position(math.random(box[1] + 1, box[3] - 1), math.random(box[2] + 1, box[4] - 1), reto.room.z)
	end
	for i = 1, math.ceil(#players / 2) do
		spots[#spots + 1] = players[math.random(#players)]:getPosition()
	end
	castSpots(reto, state, spots)
end

local CASTS = {mind = castMind, board = castBoard, seeds = castSeeds, rain = castRain}

local function castCircle(reto, state, players)
	if CASTS[reto.circle.kind] then
		return CASTS[reto.circle.kind](reto, state, players)
	elseif reto.circle.kind == "cross" then
		return castCross(reto, state, players)
	elseif reto.circle.kind == "nova" then
		return castNova(reto, state, players)
	elseif reto.circle.kind == "wave" then
		return castWave(reto, state, players)
	end
	local targets = math.ceil(#players / 2)
	for i = 1, targets do
		local j = math.random(i, #players)
		players[i], players[j] = players[j], players[i]
		local center = players[i]:getPosition()
		players[i]:sendTextMessage(MESSAGE_STATUS_WARNING, T(players[i], key(reto, "circle")))
		local function mark(left)
			if not alive(reto, state) then
				return
			end
			if left > 0 then
				circleTiles(center, 1, function(position) position:sendMagicEffect(reto.circle.mark or CONST_ME_MAGIC_BLUE) end)
				addEvent(mark, 500, left - 500)
				return
			end
			circleTiles(center, 1, function(position) position:sendMagicEffect(reto.effect) end)
			for _, player in ipairs(membersOf(reto, state)) do
				local position = player:getPosition()
				if math.max(math.abs(position.x - center.x), math.abs(position.y - center.y)) <= 1 then
					strike(reto, state, player, reto.circle.part)
				end
			end
			if reto.circle.burn then
				addEvent(burnGround, 1000, reto, state, center, reto.circle.burn.seconds)
			end
		end
		mark(reto.circle.delay)
	end
end

local function castBlizzard(reto, state, players)
	local index = math.random(#reto.room.braziers)
	local spot = reto.room.braziers[index]
	for i = 1, #reto.room.braziers do
		setBrazier(reto, i, (i == index) ~= (reto.blizzard.invert == true))
	end
	-- el fuego puede quedar fuera de la vista: se dice en que esquina esta
	for _, player in ipairs(players) do
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, key(reto, "blizzard"), reto.name, T(player, "reto.corner" .. index), reto.blizzard.delay / 1000))
	end
	local function wait(left)
		if not alive(reto, state) then
			return
		end
		if left > 0 then
			circleTiles(Position(spot[1], spot[2], reto.room.z), reto.blizzard.near, function(position)
				position:sendMagicEffect(reto.blizzard.safe or CONST_ME_HITBYFIRE)
			end)
			addEvent(wait, 1000, left - 1000)
			return
		end
		local box = reto.room.box
		for _ = 1, 45 do
			local position = Position(math.random(box[1], box[3]), math.random(box[2], box[4]), reto.room.z)
			local tile = Tile(position)
			if tile and tile:getGround() and not tile:hasFlag(TILESTATE_BLOCKSOLID) then
				position:sendMagicEffect(reto.effect)
			end
		end
		for _, player in ipairs(membersOf(reto, state)) do
			local position = player:getPosition()
			if math.max(math.abs(position.x - spot[1]), math.abs(position.y - spot[2])) > reto.blizzard.near then
				strike(reto, state, player, reto.blizzard.part)
			end
		end
		for i = 1, #reto.room.braziers do
			setBrazier(reto, i, false)
		end
	end
	wait(reto.blizzard.delay)
end

local function raiseShield(reto, state, boss, players)
	state.shield = true
	shielded[state.boss] = true
	state.guards = {}
	local spots = reto.room.guards
	for i = 1, math.min(reto.guardsBase + state.size, #spots) do
		local name = reto.guards[(i - 1) % #reto.guards + 1]
		local guard = Game.createMonster(name, Position(spots[i][1], spots[i][2], reto.room.z), false, true, 0, 0)
		if guard then
			guard:setMaxHealth(guard:getMaxHealth() * reto.guardHealth)
			guard:setHealth(guard:getMaxHealth())
			state.guards[#state.guards + 1] = guard:getId()
			guard:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
		end
	end
	tell(players, key(reto, "shield"), reto.name)
end

local function startFight(reto, state, players)
	local center = reto.room.center
	removeWild(reto)
	local boss = Game.createMonster(reto.name, Position(center[1], center[2], reto.room.z), false, true, 0, 0)
	if not boss then
		finish(reto, "reto.error")
		return
	end
	local now = os.time()
	state.phase, state.size, state.boss = "fight", #players, boss:getId()
	state.expires = now + retoSettings.duration
	state.nextShield = 1
	state.nextCircle, state.nextBlizzard = now + reto.circle.every, 0
	local health = reto.health + reto.healthPerPlayer * #players
	boss:setMaxHealth(health)
	boss:setHealth(health)
	gymSummonDamage[state.boss] = reto.damage
	boss:getPosition():sendMagicEffect(reto.effect)
	tell(players, key(reto, "start"), reto.name)
end

local function fight(reto, state, players, now)
	local boss = Monster(state.boss)
	if not boss then
		finish(reto, "reto.error")
		return
	end
	local part = boss:getHealth() / boss:getMaxHealth()
	if state.shield then
		local left = 0
		for _, id in ipairs(state.guards) do
			local guard = Monster(id)
			if guard and not guard:getMaster() then
				left = left + 1
			end
		end
		if left == 0 then
			state.shield = false
			shielded[state.boss] = nil
			tell(players, key(reto, "shield_down"), reto.name)
		elseif now % 2 == 0 then
			boss:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
		end
	elseif reto.shieldAt[state.nextShield] and part <= reto.shieldAt[state.nextShield] then
		state.nextShield = state.nextShield + 1
		raiseShield(reto, state, boss, players)
	end
	if not state.rage and part <= reto.rageAt then
		state.rage = true
		gymSummonDamage[state.boss] = reto.rageDamage
		tell(players, "reto.rage", reto.name)
	end
	-- no se juntan los dos avisos: con la ventisca en marcha no salen circulos
	if part <= reto.blizzard.from and not state.shield and now >= state.nextBlizzard then
		state.nextBlizzard = now + reto.blizzard.every
		state.nextCircle = math.max(state.nextCircle, now + reto.blizzard.delay / 1000 + 3)
		castBlizzard(reto, state, players)
	elseif now >= state.nextCircle then
		state.nextCircle = now + reto.circle.every
		-- y al reves: el ataque grande espera a que acabe este
		state.nextBlizzard = math.max(state.nextBlizzard, now + reto.circle.delay / 1000 + (reto.circle.length or reto.circle.kind == "wave" and 5 or 1))
		castCircle(reto, state, players)
	end
end

local function update(reto, state)
	local now = os.time()
	local players = membersOf(reto, state)
	if #players == 0 then
		finish(reto) -- han salido, muerto o se han desconectado todos
		return
	end
	if state.phase == "gather" then
		local left = state.startsAt - now
		for _, mark in ipairs({15, 5}) do
			if left <= mark and state.lastMark > mark then
				state.lastMark = mark
				tell(players, "reto.soon", reto.name, mark)
			end
		end
		if left <= 0 then
			startFight(reto, state, players)
		end
	elseif state.phase == "fight" then
		if now >= state.expires then
			finish(reto, "reto.time_over", reto.name)
		else
			fight(reto, state, players, now)
		end
	elseif now >= state.expires then
		finish(reto)
	end
end

local function tick(id, state)
	if retoState[id] ~= state then
		return
	end
	local reto
	for _, entry in ipairs(retoList) do
		if entry.id == id then
			reto = entry
		end
	end
	local ok, problem = pcall(update, reto, state)
	if not ok then
		print("[Retos] " .. id .. ": " .. tostring(problem))
		pcall(finish, reto, "reto.error")
		retoState[id] = nil
		return
	end
	addEvent(tick, retoSettings.tick, id, state)
end

-- ha caido una criatura (corpselevel.lua)
function retoOnDeath(creature)
	local id = creature:getId()
	for _, reto in ipairs(retoList) do
		local state = retoState[reto.id]
		if state and state.phase == "fight" and state.boss == id then
			state.phase, state.expires = "won", os.time() + retoSettings.lootTime
			shielded[id] = nil
			gymSummonDamage[id] = nil
			for _, player in ipairs(membersOf(reto, state)) do
				reward(reto, player)
				tcgOnRetoWin(player, reto.name)
			end
			return
		end
	end
end

-- por que no puede entrar ahora mismo: la clave del texto y sus datos, o nil si puede
local function refusal(player, reto)
	local state = retoState[reto.id]
	if not guaridaUnlocked(player) then
		return "reto.locked"
	elseif player:getStorageValue(storageFly) == 1 or player:getStorageValue(storageRide) == 1 or player:getStorageValue(storageSurf) > 0 then
		return "den.no_ride"
	elseif not player:getGroup():getAccess() and player:getLevel() < reto.level then
		return "den.need_level", reto.level
	elseif state and state.phase ~= "gather" then
		return "reto.busy", reto.name
	elseif state and #membersOf(reto, state) >= retoSettings.maxPlayers then
		return "reto.full", retoSettings.maxPlayers
	end
end

local function sendClient(player, ...)
	player:sendExtendedOpcode(retoSettings.opcode, table.concat({...}, "|"))
end

-- cuantos entrenadores se recomiendan
local function teamSize(reto)
	return reto.level >= 150 and 5 or 4
end

-- altares para el mapa del cliente (mappois.lua): su icono propio donde esta cada uno
function retoMapPois()
	local parts = {}
	for _, reto in ipairs(retoList) do
		local rune = reto.site.rune
		parts[#parts + 1] = table.concat({"l", rune.x, rune.y, rune.z, reto.name, reto.level, teamSize(reto)}, ":")
	end
	return table.concat(parts, ";")
end

-- ha pisado la runa del altar: se le cuenta lo que hay y decide el
function retoAsk(player, reto)
	local prize = reto.prize
	local done = player:getStorageValue(STORAGE_WEEK + reto.index) == week()
	local problem = {refusal(player, reto)}
	local state = retoState[reto.id]
	local note
	if problem[1] then
		note = T(player, unpack(problem))
	elseif state then
		note = T(player, "reto.ask_waiting", #membersOf(reto, state), math.max(1, state.startsAt - os.time()))
	else
		note = T(player, "reto.ask_gather", retoSettings.gather)
	end
	sendClient(player, "ask", reto.id, reto.name, problem[1] and "0" or "1",
		T(player, "reto.ask_title", reto.name),
		T(player, "reto.ask_level", reto.level),
		T(player, "reto.ask_team", teamSize(reto), retoSettings.maxPlayers),
		T(player, "reto.ask_warning"),
		T(player, done and "reto.guard_done" or "reto.ask_prize", prize.money, prize.count, T(player, "den.stone." .. prize.item), prize.runes),
		note, T(player, "reto.ask_enter"), T(player, "reto.ask_cancel"))
end

-- respuesta de la ventana (extendedopcode.lua): solo vale si sigue sobre la runa de ese altar
function retoOnAnswer(player, id)
	for _, reto in ipairs(retoList) do
		if reto.id == id and player:getPosition() == reto.site.rune then
			retoEnter(player, reto, reto.site.front)
			return
		end
	end
end

-- back: casilla a la que se vuelve. Devuelve true si ha entrado
function retoEnter(player, reto, back)
	local problem = {refusal(player, reto)}
	if problem[1] then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, unpack(problem)))
		return false
	end
	local state = retoState[reto.id]
	local first = state == nil
	if first then
		state = {phase = "gather", members = {}, startsAt = os.time() + retoSettings.gather, lastMark = retoSettings.gather}
	end
	player:setStorageValue(STORAGE_X, back.x)
	player:setStorageValue(STORAGE_Y, back.y)
	player:setStorageValue(STORAGE_Z, back.z)
	if hasSummons(player) then
		doRemoveSummon(player:getId())
	end
	local arrive = Position(reto.room.arrive[1], reto.room.arrive[2], reto.room.z)
	player:teleportTo(arrive)
	arrive:sendMagicEffect(CONST_ME_TELEPORT)
	state.members[player:getName()] = player:getGuid()
	if first then
		removeWild(reto)
		retoState[reto.id] = state
		tick(reto.id, state)
	end
	tell({player}, "reto.entered", reto.name, math.max(1, state.startsAt - os.time()))
	return true
end

-- portal de salida
function retoLeave(player)
	for _, state in pairs(retoState) do
		state.members[player:getName()] = nil
	end
	sendOut(player)
end

local function roomOf(position)
	for _, reto in ipairs(retoList) do
		if inRoom(reto, position) then
			return reto
		end
	end
end

function retoOnLogout(player)
	if roomOf(player:getPosition()) then
		retoLeave(player)
	end
end

function retoOnLogin(player)
	if not player:getGroup():getAccess() and roomOf(player:getPosition()) then
		sendOut(player)
	end
end

-- el reto en el que esta el jugador o, si no, el de la entrada mas cercana
local function retoNear(player)
	local position = player:getPosition()
	local best, bestDistance = roomOf(position), nil
	if best then
		return best
	end
	for _, reto in ipairs(retoList) do
		local spot = reto.site.rune
		local distance = math.max(math.abs(spot.x - position.x), math.abs(spot.y - position.y)) + 50 * math.abs(spot.z - position.z)
		if not best or distance < bestDistance then
			best, bestDistance = reto, distance
		end
	end
	return best
end

-- pruebas (/progreso reto ...): vida en %, premio de la semana, o a la entrada (reto, reto zapdos, reto raikou...)
function retoTest(player, what, value)
	local reto = retoNear(player)
	for _, entry in ipairs(retoList) do
		if entry.id == what then
			reto, what = entry, nil
		end
	end
	local state = retoState[reto.id]
	if what == "vida" and value and state and state.boss and Monster(state.boss) then
		local boss = Monster(state.boss)
		boss:setHealth(math.max(1, math.floor(boss:getMaxHealth() * value / 100)))
	elseif what == "fin" and state and state.boss and Monster(state.boss) then
		-- sin mas escudos y a punto de caer
		state.nextShield, state.guards = 99, {}
		Monster(state.boss):setHealth(1)
	elseif what == "carta" and value then
		tcgReveal(player, value)
	elseif what == "semana" then
		player:setStorageValue(STORAGE_WEEK + reto.index, 0)
	elseif not what then
		if hasSummons(player) then
			doRemoveSummon(player:getId())
		end
		player:teleportTo(reto.site.front)
	end
end

-- la estela entre sus dos columnas, y la runa que se pisa
local function placeAltar(reto)
	local stele, rune = reto.site.stele, reto.site.rune
	for dx = -1, 1 do
		local position = Position(stele.x + dx, stele.y, stele.z)
		local tile = Tile(position)
		if not tile then
			print("[Retos] Falta el suelo del altar de " .. reto.name)
			return
		end
		for _, item in ipairs(tile:getItems() or {}) do
			item:remove()
		end
		Game.createItem(dx == 0 and 20718 or reto.site.column, 1, position)
		if dx == 1 then
			Game.createItem(reto.site.image, 1, position) -- su dibujo ocupa las tres casillas
		end
	end
	local tile = Tile(rune)
	for _, item in ipairs(tile:getItems() or {}) do
		item:remove()
	end
	tile:getGround():remove()
	local item = Game.createItem(11994, 1, rune)
	item:setAttribute(ITEM_ATTRIBUTE_ACTIONID, reto.entryActionId)
end

-- pone los altares y las salas al arrancar (globalevents/scripts/startup.lua)
function retoBuild()
	for _, reto in ipairs(retoList) do
		placeAltar(reto)
		guaridaPlaceRows(reto.room, reto.room.x, reto.room.y, reto.room.z)
	end
	print(">> Retos de grupo: " .. #retoList)
end
