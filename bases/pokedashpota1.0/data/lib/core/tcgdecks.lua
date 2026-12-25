-- Barajas de cartas TCG: 20 cartas del archivador (lib/core/tcgcards.lua).
-- Una baraja no saca las cartas del archivador: solo apunta cuales usa. Si luego falta alguna (vendida...), no se puede jugar.
-- Se guardan en la tabla pkd_tcg_decks. Ademas hay barajas prestadas para todos: no dan cartas, solo dejan jugar.
-- Cliente (opcode 97): decks|<activa>|<max> y una linea por baraja: <id>~<nombre>~<n,n,n>~<prestada 1/0>~<problema>
-- Ordenes ocultas: tcgalbum barajas | guardar <id> <n,n,n> <nombre> | borrar <id> | usar <id>

local unpack = unpack or table.unpack

TCG_DECK_SIZE = 20
TCG_DECK_MAX = 6                  -- barajas propias por jugador
TCG_DECK_COPIES = 2               -- copias de cartas con el mismo nombre
TCG_DECK_COPIES_EX = 1
TCG_DECK_MAX_EX = 2               -- cartas ex distintas en una baraja
TCG_DECK_ACTIVE_STORAGE = 96998   -- id de la baraja elegida

-- prestadas: ids 101 en adelante
tcgLoanDecks = {
	[101] = {name = "Fuego", cards = {4, 4, 5, 5, 37, 37, 58, 58, 59, 59, 77, 77, 78, 78, 126, 126, 156, 156, 158, 158}},
	[102] = {name = "Agua", cards = {7, 7, 8, 8, 54, 54, 55, 55, 60, 60, 61, 61, 120, 120, 121, 121, 156, 156, 158, 158}},
	[103] = {name = "Planta", cards = {1, 1, 2, 2, 10, 10, 11, 11, 12, 12, 114, 114, 123, 123, 127, 127, 156, 156, 158, 158}},
	[104] = {name = "Rayo", cards = {25, 25, 26, 26, 81, 81, 82, 82, 100, 100, 101, 101, 125, 125, 133, 133, 135, 135, 158, 158}},
}

-- ===================== Reglas =====================
function tcgIsPokemon(n)
	local card = tcgCards[n]
	return card ~= nil and card.hp ~= nil and not card.trainerType
end

function tcgIsBasic(n)
	return tcgIsPokemon(n) and tcgCards[n].stage ~= nil and tcgCards[n].stage:sub(1, 1) == "B"
end

function tcgIsEx(n)
	return tcgCards[n].suffix == "ex"
end

-- las cartas de energia no se usan: la energia llega sola cada turno
function tcgIsPlayable(n)
	return tcgIsPokemon(n) or (tcgCards[n] ~= nil and tcgCards[n].trainerType ~= nil)
end

-- devuelve nil si la baraja vale, o la clave del texto y sus datos
function tcgDeckProblem(cards, countOwned)
	local byName, byNumber, basics, ex = {}, {}, 0, 0
	for _, n in ipairs(cards) do
		local card = tcgCards[n]
		if not card or not tcgIsPlayable(n) then
			return "decks.bad_card", card and card.name or tostring(n)
		end
		byName[card.name] = (byName[card.name] or 0) + 1
		byNumber[n] = (byNumber[n] or 0) + 1
		local limit = tcgIsEx(n) and TCG_DECK_COPIES_EX or TCG_DECK_COPIES
		if byName[card.name] > limit then
			return "decks.copies", card.name, limit
		end
		if tcgIsEx(n) then
			ex = ex + 1
			if ex > TCG_DECK_MAX_EX then
				return "decks.max_ex", TCG_DECK_MAX_EX
			end
		end
		if tcgIsBasic(n) then
			basics = basics + 1
		end
	end
	if countOwned then
		for n, count in pairs(byNumber) do
			if countOwned(n) < count then
				return "decks.not_owned", tcgCardLabel(n)
			end
		end
	end
	if #cards ~= TCG_DECK_SIZE then
		return "decks.size", #cards, TCG_DECK_SIZE
	end
	if basics == 0 then
		return "decks.no_basic"
	end
	return nil
end

-- ===================== Guardado =====================
local cache = {}  -- [guid] = {[id] = {name, cards}}

local function ensureTable()
	if tcgDeckTableReady then
		return
	end
	db.query([[CREATE TABLE IF NOT EXISTS `pkd_tcg_decks` (
		`player_id` INT NOT NULL, `slot` INT NOT NULL, `name` VARCHAR(32) NOT NULL, `cards` VARCHAR(255) NOT NULL,
		PRIMARY KEY (`player_id`, `slot`)
	) ENGINE=InnoDB DEFAULT CHARSET=utf8]])
	tcgDeckTableReady = true
end

local function parseCards(text)
	local cards = {}
	for n in (text or ""):gmatch("%d+") do
		cards[#cards + 1] = tonumber(n)
	end
	return cards
end

local function ownDecks(player)
	local guid = player:getGuid()
	if cache[guid] then
		return cache[guid]
	end
	ensureTable()
	local decks = {}
	local resultId = db.storeQuery("SELECT `slot`, `name`, `cards` FROM `pkd_tcg_decks` WHERE `player_id` = " .. guid)
	if resultId then
		repeat
			decks[result.getNumber(resultId, "slot")] = {name = result.getString(resultId, "name"), cards = parseCards(result.getString(resultId, "cards"))}
		until not result.next(resultId)
		result.free(resultId)
	end
	cache[guid] = decks
	return decks
end

function tcgForgetDecks(player)
	cache[player:getGuid()] = nil
end

function Player.getTcgDeck(self, id)
	return tcgLoanDecks[id] or ownDecks(self)[id]
end

function Player.getActiveTcgDeckId(self)
	local id = self:getStorageValue(TCG_DECK_ACTIVE_STORAGE)
	return self:getTcgDeck(id) and id or 101
end

-- problema de una baraja del jugador (las prestadas valen siempre), ya en su idioma; nil si vale
function Player.getTcgDeckProblem(self, id)
	local deck = self:getTcgDeck(id)
	if not deck then
		return T(self, "decks.none")
	end
	if tcgLoanDecks[id] then
		return nil
	end
	local problem = {tcgDeckProblem(deck.cards, function(n) return self:getTcgCount(n) end)}
	return problem[1] and T(self, unpack(problem)) or nil
end

function Player.sendTcgDecks(self)
	local lines = {"decks|" .. self:getActiveTcgDeckId() .. "|" .. TCG_DECK_MAX}
	local function add(id, deck, loan)
		local name = loan and T(self, "decks.loan", deck.name) or deck.name
		lines[#lines + 1] = table.concat({id, name, table.concat(deck.cards, ","), loan and 1 or 0, self:getTcgDeckProblem(id) or ""}, "~")
	end
	local decks = ownDecks(self)
	for id = 1, TCG_DECK_MAX do
		if decks[id] then
			add(id, decks[id], false)
		end
	end
	for id = 101, 104 do
		add(id, tcgLoanDecks[id], true)
	end
	self:sendExtendedOpcode(TCG_OPCODE, table.concat(lines, "\n"))
end

-- el nombre llega del cliente: solo letras, numeros y espacios
local function cleanName(name)
	name = (name or ""):gsub("[^%w \192-\255]", ""):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
	return name:sub(1, 20)
end

function tcgDeckCommand(player, cmd, rest)
	if cmd == "barajas" then
		player:sendTcgDecks()
		return true
	end
	local id, more = rest:match("^(%d+)%s*(.*)$")
	id = tonumber(id)
	if cmd == "usar" then
		if id and player:getTcgDeck(id) then
			player:setStorageValue(TCG_DECK_ACTIVE_STORAGE, id)
			player:sendTcgDecks()
		end
		return true
	elseif cmd == "guardar" then
		if not id or id < 1 or id > TCG_DECK_MAX then
			return true
		end
		local list, name = more:match("^([%d,]*)%s*(.*)$")
		local cards = parseCards(list)
		if #cards > TCG_DECK_SIZE then
			return true
		end
		-- se puede guardar a medias; solo se exige que las cartas existan, sean suyas y no pasen de copias
		local problem = {tcgDeckProblem(cards, function(n) return player:getTcgCount(n) end)}
		if problem[1] and problem[1] ~= "decks.size" and problem[1] ~= "decks.no_basic" then
			player:sendCancelMessage(T(player, unpack(problem)))
			return true
		end
		name = cleanName(name)
		if name == "" then
			name = T(player, "decks.default_name", id)
		end
		table.sort(cards)
		ownDecks(player)[id] = {name = name, cards = cards}
		ensureTable()
		db.query("REPLACE INTO `pkd_tcg_decks` (`player_id`, `slot`, `name`, `cards`) VALUES (" .. player:getGuid() .. ", " .. id .. ", " ..
			db.escapeString(name) .. ", " .. db.escapeString(table.concat(cards, ",")) .. ")")
		if not problem[1] then
			player:setStorageValue(TCG_DECK_ACTIVE_STORAGE, id)
		end
		player:sendTcgDecks()
		return true
	elseif cmd == "borrar" then
		if id and ownDecks(player)[id] then
			ownDecks(player)[id] = nil
			db.query("DELETE FROM `pkd_tcg_decks` WHERE `player_id` = " .. player:getGuid() .. " AND `slot` = " .. id)
			player:sendTcgDecks()
		end
		return true
	end
	return false
end
