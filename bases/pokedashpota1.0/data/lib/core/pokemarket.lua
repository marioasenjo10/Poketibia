-- Mercado global entre jugadores (estilo PKA). Cliente: modules/game_pokemarket.
--
-- * Se abre desde el boton "Mercado" del cliente, pero solo cerca de una tienda (NPC "mark").
-- * Se venden objetos y Pokemon: una Pokeball guarda todo en ITEM_ATTRIBUTE_SPECIAL (texto), asi que
--   cada oferta guarda id del objeto + cantidad + ese texto, y al comprarla se recrea identica.
-- * Comprar cobra del banco. Al vendedor se le ingresa en el banco (conectado o no) menos la comision,
--   y le queda un aviso en "Recibidos".
-- * Lo comprado, lo cancelado y lo caducado va a "Recibidos" (la taquilla): se recoge desde la ventana.
--   Los Pokemon solo se recogen al cinturon: si esta lleno, se quedan en "Recibidos".
--
-- * Las cartas TCG (lib/core/tcgcards.lua) no son objetos: su oferta lleva el archivador como objeto y "tcg:<carta>" en el
--   texto. Salen del archivador al venderlas y entran en el al comprarlas o recogerlas. No se venden las copias de una baraja.
--
-- Cliente -> servidor: talkaction "pokemarket ..." (los opcodes cliente->servidor no llegan aqui)
--   open | list <cat> <pag> [busqueda] | buy <id> <cant> <cat> <pag> [busqueda] | inv
--   drag <contenedor> <casilla> | sell <n> <cant> <precio> | mine | cancel <id> | locker | take <id|all>
-- Servidor -> cliente: opcode 77, primera linea "tipo|...", despues una fila por linea (campos con |).

OPCODE_MARKET = 77

pokeMarket = {
	tax = 0.05,                    -- comision que se descuenta al vendedor
	duration = 7 * 24 * 60 * 60,   -- las ofertas caducan a los 7 dias y vuelven a "Recibidos"
	maxOffers = 20,                -- ofertas a la vez por jugador
	pageSize = 10,
	maxPrice = 999999999,
	shopRadius = 8,                -- distancia maxima a un tendero para usar el mercado
	categories = {"todo", "pokemon", "balls", "stones", "potions", "runas", "cartas", "otros"},
}

local SEP = "|"

local function clean(text)
	return (tostring(text or ""):gsub("[|\n\r]", " "))
end

-- numero de carta TCG de una oferta, o nil si es otra cosa
local function cardOf(special)
	local n = tonumber(special:match("^tcg:(%d+)$"))
	return n and tcgCards[n] and n or nil
end

-- icono que pinta el cliente: el Pokemon o la carta
local function iconOf(offer)
	local card = cardOf(offer.special)
	if card then
		return "card:" .. card
	end
	return offer.category == "pokemon" and (offer.name:match("^(.-) %+%d+$") or offer.name) or ""
end

-- ===================== Tablas de la base de datos =====================
local function ensureTables()
	if pokeMarketTablesReady then
		return
	end
	db.query([[CREATE TABLE IF NOT EXISTS `pkd_market_offers` (
		`id` INT NOT NULL AUTO_INCREMENT, `player_id` INT NOT NULL, `player_name` VARCHAR(255) NOT NULL,
		`itemid` INT NOT NULL, `count` INT NOT NULL, `special` TEXT NOT NULL, `name` VARCHAR(255) NOT NULL,
		`category` VARCHAR(16) NOT NULL, `price` BIGINT NOT NULL, `created` INT NOT NULL,
		PRIMARY KEY (`id`), KEY `category` (`category`), KEY `player_id` (`player_id`)
	) ENGINE=InnoDB DEFAULT CHARSET=utf8]])
	db.query([[CREATE TABLE IF NOT EXISTS `pkd_market_locker` (
		`id` INT NOT NULL AUTO_INCREMENT, `player_id` INT NOT NULL, `itemid` INT NOT NULL, `count` INT NOT NULL,
		`special` TEXT NOT NULL, `name` VARCHAR(255) NOT NULL, `reason` VARCHAR(255) NOT NULL, `created` INT NOT NULL,
		PRIMARY KEY (`id`), KEY `player_id` (`player_id`)
	) ENGINE=InnoDB DEFAULT CHARSET=utf8]])
	pokeMarketTablesReady = true
end

local function readAll(query, columns)
	local list = {}
	local resultId = db.storeQuery(query)
	if not resultId then
		return list
	end
	repeat
		local row = {}
		for name, kind in pairs(columns) do
			if kind == "s" then
				row[name] = result.getString(resultId, name)
			else
				row[name] = result.getNumber(resultId, name)
			end
		end
		list[#list + 1] = row
	until not result.next(resultId)
	result.free(resultId)
	return list
end

-- ===================== Tiendas (donde se puede usar) =====================
local shopPositions

local function loadShops()
	shopPositions = {}
	local file = io.open("data/world/map-spawn.xml", "r")
	if not file then
		return
	end
	local cx, cy, cz = 0, 0, 7
	for line in file:lines() do
		local sx, sy, sz = line:match('<spawn%s+centerx="(%d+)"%s+centery="(%d+)"%s+centerz="(%d+)"')
		if sx then
			cx, cy, cz = tonumber(sx), tonumber(sy), tonumber(sz)
		end
		local name, x, y = line:match('<npc%s+name="([^"]+)"%s+x="(%-?%d+)"%s+y="(%-?%d+)"')
		if name and name:lower() == "mark" then
			shopPositions[#shopPositions + 1] = {x = cx + tonumber(x), y = cy + tonumber(y), z = cz}
		end
	end
	file:close()
end

-- maquina o taquilla que ha usado cada jugador: a su lado el mercado funciona aunque no haya tendero cerca
local usedMachines = {}

local function nearShop(player)
	if player:getGroup():getAccess() then
		return true
	end
	local machine = usedMachines[player:getGuid()]
	local here = player:getPosition()
	if machine and machine.z == here.z and math.abs(machine.x - here.x) <= pokeMarket.shopRadius
		and math.abs(machine.y - here.y) <= pokeMarket.shopRadius then
		return true
	end
	if not shopPositions then
		loadShops()
	end
	local pos = player:getPosition()
	for _, shop in ipairs(shopPositions) do
		if shop.z == pos.z and math.abs(shop.x - pos.x) <= pokeMarket.shopRadius and math.abs(shop.y - pos.y) <= pokeMarket.shopRadius then
			return true
		end
	end
	return false
end

-- ===================== Objetos =====================
local badgeIds

local function isBadge(itemId)
	if not badgeIds then
		badgeIds = {}
		for _, quest in pairs(quests or {}) do
			for _, prize in ipairs(quest.prizes or {}) do
				for _, badge in ipairs(prize.badges or {}) do
					if badge.add then badgeIds[badge.add] = true end
					if badge.remove then badgeIds[badge.remove] = true end
				end
			end
		end
	end
	return badgeIds[itemId] == true
end

local emptyBallIds, pokemonOutBallIds

local function loadBallIds()
	emptyBallIds, pokemonOutBallIds = {}, {}
	for _, ball in pairs(balls or {}) do
		emptyBallIds[ball.emptyId] = true
		pokemonOutBallIds[ball.usedOff] = true
	end
end

local function specialOf(item)
	if item:hasAttribute(ITEM_ATTRIBUTE_SPECIAL) then
		return item:getAttribute(ITEM_ATTRIBUTE_SPECIAL) or ""
	end
	return ""
end

local function titleCase(text)
	return (text:gsub("(%a)([%w']*)", function(first, rest) return first:upper() .. rest end))
end

-- nombre, categoria y Pokemon (para el icono) de un objeto
local function describe(itemId, special, pokeName, boost)
	if not emptyBallIds then
		loadBallIds()
	end
	if pokeName and pokeName ~= "" then
		local name = pokeName .. ((boost or 0) > 0 and (" +" .. boost) or "")
		return name, "pokemon", pokeName
	end
	local itemName = titleCase(ItemType(itemId):getName())
	local lower = itemName:lower()
	local category = "otros"
	if emptyBallIds[itemId] then
		category = "balls"
	elseif (getRuneTypeByItemId and getRuneTypeByItemId(itemId)) or itemId == RUNE_BLANK_ID or itemId == RUNE_FRAGMENT_ID then
		category = "runas"
	elseif lower:find("stone", 1, true) then
		category = "stones"
	elseif lower:find("potion", 1, true) or lower:find("revive", 1, true) or lower:find("elixir", 1, true) then
		category = "potions"
	end
	return itemName, category, ""
end

local function describeItem(item)
	local name, category, icon = describe(item:getId(), specialOf(item), item:getSpecialAttribute("pokeName"), tonumber(item:getSpecialAttribute("pokeBoost")) or 0)
	-- orbe de evolucion shiny: se ve a que shiny evoluciona
	local evoTarget = shinyOrbByItemId and shinyOrbByItemId[item:getId()] and item:getSpecialAttribute("evoTarget")
	if evoTarget then
		name = name .. " (" .. evoTarget .. ")"
	end
	return name, category, icon
end

-- objetos que se pueden vender: mochila (y lo que tenga dentro) y cinturon de Pokemon
local function sellableItems(player)
	if not emptyBallIds then
		loadBallIds()
	end
	local list = {}
	local function walk(container, depth)
		if depth > 10 then return end
		for slot = 0, container:getSize() - 1 do
			local item = container:getItem(slot)
			if item then
				if item:isContainer() then
					walk(item, depth + 1)
				else
					local itemType = ItemType(item:getId())
					local inUse = item:getSpecialAttribute("isBeingUsed") == 1 or pokemonOutBallIds[item:getId()]
					if itemType:isMovable() and not isBadge(item:getId()) and not inUse and item:getId() ~= BIKE_ID
						and item:getId() ~= TCG_BINDER_ITEM and item:getSpecialAttribute("pokeStarter") ~= 1
						and not COIN_VALUES[item:getId()] then
						local name, category, icon = describeItem(item)
						list[#list + 1] = {itemid = item:getId(), count = math.max(1, item:getCount()), special = specialOf(item),
							name = name, category = category, icon = icon}
					end
				end
			end
		end
	end
	local backpack = player:getSlotItem(CONST_SLOT_BACKPACK)
	if backpack and backpack:isContainer() then
		walk(backpack, 0)
	end
	local belt = player.getPokemonBelt and player:getPokemonBelt()
	if belt then
		walk(belt, 0)
	end
	return list
end

-- cartas del archivador con copias que no use ninguna baraja
local function sellableCards(player)
	local list = {}
	for n in pairs(tcgCards) do
		local free = player:getTcgCount(n) > 0 and tcgFreeCopies(player, n) or 0
		if free > 0 then
			list[#list + 1] = {itemid = TCG_BINDER_ITEM, count = free, special = "tcg:" .. n, name = tcgCardLabel(n), category = "cartas", icon = "card:" .. n, card = n}
		end
	end
	table.sort(list, function(a, b) return a.card < b.card end)
	return list
end

-- busca en el inventario un objeto igual (id + atributos) con al menos esa cantidad
local function findItem(player, itemId, special, count)
	local found
	local function walk(container, depth)
		if found or depth > 10 then return end
		for slot = 0, container:getSize() - 1 do
			local item = container:getItem(slot)
			if item then
				if item:isContainer() then
					walk(item, depth + 1)
				elseif item:getId() == itemId and specialOf(item) == special and math.max(1, item:getCount()) >= count
					and item:getSpecialAttribute("isBeingUsed") ~= 1 then
					found = item
					return
				end
			end
			if found then return end
		end
	end
	local backpack = player:getSlotItem(CONST_SLOT_BACKPACK)
	if backpack and backpack:isContainer() then walk(backpack, 0) end
	local belt = player.getPokemonBelt and player:getPokemonBelt()
	if belt and not found then walk(belt, 0) end
	return found
end

local function formatMoney(n)
	local s = tostring(math.floor(n))
	local formatted = s:reverse():gsub("(%d%d%d)", "%1."):reverse()
	return "$" .. formatted:gsub("^%.", "")
end

local function refreshPokemon(player)
	if player.refreshPokemonBar then
		pcall(player.refreshPokemonBar, player, {}, {})
	end
end

-- ===================== Ficha de un Pokemon (al pasar el raton) =====================
local BALL_NAMES = {pokeball = "Poke Ball", greatball = "Great Ball", superball = "Super Ball", ultraball = "Ultra Ball",
	premierball = "Premier Ball", safariball = "Safari Ball"}
local TYPE_NAMES = {normal = "Normal", fire = "Fuego", water = "Agua", grass = "Planta", electric = "Electrico", ice = "Hielo",
	fighting = "Lucha", poison = "Veneno", venon = "Veneno", ground = "Tierra", flying = "Volador", psychic = "Psiquico",
	bug = "Bicho", rock = "Roca", ghost = "Fantasma", dragon = "Dragon", dark = "Siniestro", steel = "Acero", fairy = "Hada"}

-- Avisos y motivos que se guardan en la base de datos: van como "~codigo~dato..." para que cada uno los lea
-- en su idioma (el vendedor puede estar desconectado). Lo guardado antes (texto normal) se ve tal cual.
local function marketNote(...)
	return "~" .. table.concat({...}, "~")
end

local function marketText(player, stored)
	if stored:sub(1, 1) ~= "~" then
		return stored
	end
	local parts = {}
	for part in stored:sub(2):gmatch("[^~]+") do
		parts[#parts + 1] = part
	end
	local code = parts[1]
	if code == "expired" then
		return T(player, "market.reason_expired")
	elseif code == "cancelled" then
		return T(player, "market.reason_cancelled")
	elseif code == "sale" then
		return T(player, "market.reason_sale")
	elseif code == "bet" then
		return T(player, "market.reason_bet")
	elseif code == "daily" then
		return T(player, "market.reason_daily")
	elseif code == "bought" then
		return T(player, "market.reason_bought", parts[2] or "?")
	elseif code == "sold" then
		return T(player, "market.note_sold", parts[2] or "?", parts[3] or "?", parts[4] or "?", parts[5] or "?")
	end
	return stored
end

local function cardInfo(player, n)
	local card = tcgCards[n]
	local lines = {T(player, "market.card_rarity", card.rarity)}
	if card.hp then
		lines[#lines + 1] = T(player, "market.card_hp", card.hp, table.concat(card.types or {}, " / "))
	end
	for _, ability in ipairs(card.abilities or {}) do
		lines[#lines + 1] = ability.name
	end
	for _, attack in ipairs(card.attacks or {}) do
		lines[#lines + 1] = attack.name .. (attack.damage ~= "" and (": " .. attack.damage) or "")
	end
	for i, line in ipairs(lines) do
		lines[i] = clean(line):gsub(";", ",")
	end
	return table.concat(lines, ";")
end

-- texto de la ficha, con las lineas separadas por ";" ("" si el objeto no es un Pokemon).
-- Sale de lo guardado en la Pokeball, asi que vale tambien para las ofertas de la base de datos.
local function pokemonInfo(player, itemId, special)
	local card = cardOf(special)
	if card then
		return cardInfo(player, card)
	end
	local data = special ~= "" and unserializeTable(special)
	local name = data and data.pokeName
	if not name or name == "" then
		return ""
	end
	local lines = {}
	local function add(text)
		lines[#lines + 1] = (clean(text):gsub(";", ","))
	end
	local monsterType = MonsterType(name)
	if monsterType then
		local types = {}
		for _, race in ipairs({monsterType:getRaceName(), monsterType:getRace2Name()}) do
			if race and race ~= "none" then
				types[#types + 1] = TYPE_NAMES[race] and TPhrase(player, TYPE_NAMES[race]) or titleCase(race)
			end
		end
		if #types > 0 then
			add(T(player, "info.type", table.concat(types, " / ")))
		end
	end
	add("Ball: " .. (getBallKey(itemId) == "lamp" and T(player, "info.lamp") or BALL_NAMES[getBallKey(itemId)] or titleCase(getBallKey(itemId))))
	add(T(player, "info.level", getPokemonRequiredLevel(name)))
	add("Boost: +" .. (tonumber(data.pokeBoost) or 0))
	add(T(player, "info.love", tonumber(data.pokeLove) or 0))
	local health, maxHealth = tonumber(data.pokeHealth) or 0, tonumber(data.pokeMaxHealth) or 0
	if health <= 0 then
		add(T(player, "info.fainted"))
	elseif maxHealth > 0 then
		add(T(player, "info.health", math.max(1, math.min(100, math.floor(health * 100 / maxHealth)))))
	end
	local runes = type(data.runes) == "table" and data.runes or {}
	local hasRunes = false
	for _, key in ipairs(runeTypeOrder or {}) do
		if runes[key] then
			hasRunes = true
			add(runeLabel(key, runes[key], player) .. " (" .. runeEffectText(key, runes[key], player) .. ")")
		end
	end
	if not hasRunes then
		add(T(player, "info.no_runes"))
	end
	if monsterType then
		local moves = {}
		for i, move in ipairs(monsterType:getMoveList()) do
			if i > #moveWords then break end
			moves[#moves + 1] = titleCase(move.name)
		end
		-- de tres en tres para que la ficha no salga muy ancha
		for i = 1, #moves, 3 do
			add((i == 1 and T(player, "info.moves") or "") .. table.concat(moves, ", ", i, math.min(i + 2, #moves)))
		end
	end
	return table.concat(lines, ";")
end

-- ===================== Envio al cliente =====================
local function send(player, kind, header, lines)
	local out = {kind .. SEP .. table.concat(header or {}, SEP)}
	for _, line in ipairs(lines or {}) do
		out[#out + 1] = table.concat(line, SEP)
	end
	player:sendExtendedOpcode(OPCODE_MARKET, table.concat(out, "\n"))
end

local function sendMessage(player, text, ok)
	send(player, "msg", {ok and 1 or 0, clean(text)})
end

local function clientId(itemId)
	return ItemType(itemId):getClientId()
end

local function timeLeft(created)
	local left = math.max(0, created + pokeMarket.duration - os.time())
	local days = math.floor(left / 86400)
	local hours = math.floor((left % 86400) / 3600)
	if days > 0 then
		return days .. "d " .. hours .. "h"
	end
	return hours .. "h " .. math.floor((left % 3600) / 60) .. "m"
end

-- pasa una oferta a "Recibidos" de su dueno, todo o nada
local function offerToLocker(offer, playerId, note)
	if not db.query("START TRANSACTION") then
		return false
	end
	if db.query("INSERT INTO `pkd_market_locker` (`player_id`, `itemid`, `count`, `special`, `name`, `reason`, `created`) VALUES (" ..
		playerId .. ", " .. offer.itemid .. ", " .. offer.count .. ", " .. db.escapeString(offer.special) .. ", " ..
		db.escapeString(offer.name) .. ", " .. db.escapeString(note) .. ", " .. os.time() .. ")")
		and db.query("DELETE FROM `pkd_market_offers` WHERE `id` = " .. offer.id) then
		return db.query("COMMIT")
	end
	db.query("ROLLBACK")
	return false
end

local lastExpireCheck = 0
local function expireOffers()
	local now = os.time()
	if now - lastExpireCheck < 60 then
		return
	end
	lastExpireCheck = now
	local old = readAll("SELECT `id`, `player_id`, `itemid`, `count`, `special`, `name` FROM `pkd_market_offers` WHERE `created` < " ..
		(now - pokeMarket.duration), {id = "n", player_id = "n", itemid = "n", count = "n", special = "s", name = "s"})
	for _, offer in ipairs(old) do
		offerToLocker(offer, offer.player_id, marketNote("expired"))
	end
end

local function lockerCount(player)
	local resultId = db.storeQuery("SELECT COUNT(*) AS `n` FROM `pkd_market_locker` WHERE `player_id` = " .. player:getGuid())
	local n = 0
	if resultId then
		n = result.getNumber(resultId, "n")
		result.free(resultId)
	end
	return n
end

local function validCategory(category)
	for _, c in ipairs(pokeMarket.categories) do
		if c == category then return true end
	end
	return false
end

function Player.sendMarketList(self, category, page, search)
	ensureTables()
	expireOffers()
	category = validCategory(category) and category or "todo"
	search = clean(search or ""):sub(1, 30)
	local where = {}
	if category ~= "todo" then
		where[#where + 1] = "`category` = " .. db.escapeString(category)
	end
	if search ~= "" then
		where[#where + 1] = "`name` LIKE " .. db.escapeString("%" .. search:gsub("[%%_]", "") .. "%")
	end
	local whereSql = #where > 0 and (" WHERE " .. table.concat(where, " AND ")) or ""
	local total = 0
	local resultId = db.storeQuery("SELECT COUNT(*) AS `n` FROM `pkd_market_offers`" .. whereSql)
	if resultId then
		total = result.getNumber(resultId, "n")
		result.free(resultId)
	end
	local pages = math.max(1, math.ceil(total / pokeMarket.pageSize))
	page = math.min(math.max(1, tonumber(page) or 1), pages)
	local offers = readAll("SELECT `id`, `player_id`, `player_name`, `itemid`, `count`, `special`, `name`, `category`, `price`, `created` FROM `pkd_market_offers`" ..
		whereSql .. " ORDER BY `created` DESC LIMIT " .. pokeMarket.pageSize .. " OFFSET " .. ((page - 1) * pokeMarket.pageSize),
		{id = "n", player_id = "n", player_name = "s", itemid = "n", count = "n", special = "s", name = "s", category = "s", price = "n", created = "n"})
	local lines = {}
	for _, o in ipairs(offers) do
		local icon = iconOf(o)
		lines[#lines + 1] = {o.id, clientId(o.itemid), clean(o.name), clean(o.player_name), o.count, o.price,
			timeLeft(o.created), o.category, clean(icon), o.player_id == self:getGuid() and 1 or 0, pokemonInfo(self, o.itemid, o.special)}
	end
	send(self, "list", {category, page, pages, total, self:getBankBalance(), lockerCount(self), clean(search)}, lines)
end

local marketSnapshots = {}

-- dragged: objeto arrastrado a la ventana; se devuelve su fila para dejarla elegida
function Player.sendMarketInventory(self, dragged)
	local items = sellableItems(self)
	for _, card in ipairs(sellableCards(self)) do
		items[#items + 1] = card
	end
	marketSnapshots[self:getGuid()] = items
	local lines, picked, more, size = {}, 0, {}, 0
	for index, item in ipairs(items) do
		if dragged and picked == 0 and item.itemid == dragged:getId() and item.special == specialOf(dragged)
			and item.count == math.max(1, dragged:getCount()) then
			picked = index
		end
		local line = {index, clientId(item.itemid), clean(item.name), item.count, item.category, clean(item.icon),
			pokemonInfo(self, item.itemid, item.special)}
		-- en trozos: un mensaje no puede pasar de 8 KB
		local length = #table.concat(line, SEP) + 1
		if size + length > 7000 and #lines > 0 then
			more[#more + 1] = lines
			lines, size = {}, 0
		end
		lines[#lines + 1] = line
		size = size + length
	end
	more[#more + 1] = lines
	send(self, "inv", {self:getBankBalance(), pokeMarket.tax, picked}, more[1])
	for i = 2, #more do
		send(self, "invmore", {}, more[i])
	end
	return picked
end

-- objeto arrastrado desde una mochila abierta o desde el cinturon de Pokemon
local function marketDrag(player, containerId, slot)
	containerId, slot = tonumber(containerId), tonumber(slot)
	local container = containerId and player:getContainerById(containerId)
	local item = container and slot and container:getItem(slot)
	if player:sendMarketInventory(item) == 0 then
		sendMessage(player, T(player, "market.cant_sell"))
	end
end

function Player.sendMarketOwnOffers(self)
	ensureTables()
	expireOffers()
	local offers = readAll("SELECT `id`, `itemid`, `count`, `special`, `name`, `category`, `price`, `created` FROM `pkd_market_offers` WHERE `player_id` = " ..
		self:getGuid() .. " ORDER BY `created` DESC", {id = "n", itemid = "n", count = "n", special = "s", name = "s", category = "s", price = "n", created = "n"})
	local lines = {}
	for _, o in ipairs(offers) do
		local icon = iconOf(o)
		lines[#lines + 1] = {o.id, clientId(o.itemid), clean(o.name), o.count, o.price, timeLeft(o.created), clean(icon), pokemonInfo(self, o.itemid, o.special)}
	end
	send(self, "mine", {#offers, pokeMarket.maxOffers}, lines)
end

function Player.sendMarketLocker(self)
	ensureTables()
	expireOffers()
	local items = readAll("SELECT `id`, `itemid`, `count`, `special`, `name`, `reason`, `created` FROM `pkd_market_locker` WHERE `player_id` = " ..
		self:getGuid() .. " ORDER BY `created` DESC LIMIT 100", {id = "n", itemid = "n", count = "n", special = "s", name = "s", reason = "s", created = "n"})
	local lines = {}
	for _, l in ipairs(items) do
		lines[#lines + 1] = {l.id, l.itemid > 0 and clientId(l.itemid) or 0, clean(marketText(self, l.name)), l.count, clean(marketText(self, l.reason)),
			os.date("%d/%m %H:%M", l.created), l.itemid > 0 and pokemonInfo(self, l.itemid, l.special) or "", cardOf(l.special) and iconOf(l) or ""}
	end
	send(self, "locker", {#items}, lines)
end

-- ===================== Acciones =====================
local function marketSell(player, index, count, price)
	local snapshot = marketSnapshots[player:getGuid()]
	local entry = snapshot and snapshot[index]
	if not entry then
		return sendMessage(player, T(player, "market.item_gone"))
	end
	count = math.floor(tonumber(count) or 0)
	price = math.floor(tonumber(price) or 0)
	if count < 1 or count > entry.count then
		return sendMessage(player, T(player, "market.bad_count", entry.count))
	end
	if price < 1 or price > pokeMarket.maxPrice then
		return sendMessage(player, T(player, "market.bad_price"))
	end
	local resultId = db.storeQuery("SELECT COUNT(*) AS `n` FROM `pkd_market_offers` WHERE `player_id` = " .. player:getGuid())
	local current = 0
	if resultId then
		current = result.getNumber(resultId, "n")
		result.free(resultId)
	end
	if current >= pokeMarket.maxOffers then
		return sendMessage(player, T(player, "market.max_offers", pokeMarket.maxOffers))
	end
	local item = not entry.card and findItem(player, entry.itemid, entry.special, count)
	if entry.card and tcgFreeCopies(player, entry.card) < count or not entry.card and not item then
		return sendMessage(player, T(player, "market.not_found"))
	end
	local isPokemon = entry.category == "pokemon"
	-- primero la oferta: si la base de datos falla, no se pierde nada
	local listed = db.query("INSERT INTO `pkd_market_offers` (`player_id`, `player_name`, `itemid`, `count`, `special`, `name`, `category`, `price`, `created`) VALUES (" ..
		player:getGuid() .. ", " .. db.escapeString(player:getName()) .. ", " .. entry.itemid .. ", " .. count .. ", " ..
		db.escapeString(entry.special) .. ", " .. db.escapeString(entry.name) .. ", " .. db.escapeString(entry.category) .. ", " ..
		price .. ", " .. os.time() .. ")")
	if not listed then
		return sendMessage(player, T(player, "market.remove_failed"))
	end
	if entry.card then
		player:setTcgCount(entry.card, player:getTcgCount(entry.card) - count)
	elseif not item:remove(count) then
		db.query("DELETE FROM `pkd_market_offers` WHERE `player_id` = " .. player:getGuid() .. " ORDER BY `id` DESC LIMIT 1")
		return sendMessage(player, T(player, "market.remove_failed"))
	end
	-- se guarda ya: si el servidor cae, lo vendido no vuelve a aparecer en el inventario
	tcgSaveNow(player)
	if isPokemon then
		refreshPokemon(player)
	end
	sendMessage(player, T(player, "market.listed", count, entry.name, formatMoney(price)), true)
	player:sendMarketInventory()
end

local function payOwner(sellerId, sellerName, amount, note)
	local seller = Player(sellerName)
	if seller and seller:getGuid() == sellerId then
		seller:addMoney(amount)
		tcgSaveNow(seller)
		seller:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(seller, "market.tag", marketText(seller, note)))
	else
		db.query("UPDATE `players` SET `balance` = `balance` + " .. amount .. " WHERE `id` = " .. sellerId)
	end
	db.query("INSERT INTO `pkd_market_locker` (`player_id`, `itemid`, `count`, `special`, `name`, `reason`, `created`) VALUES (" ..
		sellerId .. ", 0, 0, '', " .. db.escapeString(note) .. ", " .. db.escapeString(marketNote("sale")) .. ", " .. os.time() .. ")")
end

local function marketBuy(player, offerId, count)
	ensureTables()
	local offer = readAll("SELECT `id`, `player_id`, `player_name`, `itemid`, `count`, `special`, `name`, `category`, `price` FROM `pkd_market_offers` WHERE `id` = " ..
		math.floor(tonumber(offerId) or 0), {id = "n", player_id = "n", player_name = "s", itemid = "n", count = "n", special = "s", name = "s", category = "s", price = "n"})[1]
	if not offer then
		return sendMessage(player, T(player, "market.taken"))
	end
	if offer.player_id == player:getGuid() then
		return sendMessage(player, T(player, "market.own_offer"))
	end
	count = math.floor(tonumber(count) or offer.count)
	if count < 1 or count > offer.count then
		count = offer.count
	end
	if offer.category == "pokemon" then
		count = offer.count
	end
	local card = cardOf(offer.special)
	if offer.category == "cartas" and not card then
		return sendMessage(player, T(player, "market.taken"))
	end
	local total = offer.price * count
	if not player:removeMoney(total) then
		return sendMessage(player, T(player, "market.no_money", formatMoney(total)))
	end
	if card then
		-- las cartas van directas al archivador. Se guarda antes de retirar la oferta: si el servidor cae entre medias, nadie pierde nada
		player:setTcgCount(card, player:getTcgCount(card) + count)
		tcgSaveNow(player)
	end
	local claimed
	if count == offer.count then
		claimed = db.query("DELETE FROM `pkd_market_offers` WHERE `id` = " .. offer.id)
	else
		claimed = db.query("UPDATE `pkd_market_offers` SET `count` = `count` - " .. count .. " WHERE `id` = " .. offer.id)
	end
	if not claimed then
		player:addMoney(total)
		if card then
			player:setTcgCount(card, player:getTcgCount(card) - count)
			tcgSaveNow(player)
		end
		return sendMessage(player, T(player, "market.taken"))
	end
	if not card then
		db.query("INSERT INTO `pkd_market_locker` (`player_id`, `itemid`, `count`, `special`, `name`, `reason`, `created`) VALUES (" ..
			player:getGuid() .. ", " .. offer.itemid .. ", " .. count .. ", " .. db.escapeString(offer.special) .. ", " ..
			db.escapeString(offer.name) .. ", " .. db.escapeString(marketNote("bought", offer.player_name)) .. ", " .. os.time() .. ")")
		tcgSaveNow(player)
	end
	local net = math.floor(total * (1 - pokeMarket.tax))
	payOwner(offer.player_id, offer.player_name, net, marketNote("sold", count, offer.name, player:getName(), formatMoney(net)))
	sendMessage(player, T(player, card and "market.bought_card" or "market.bought", count, offer.name, formatMoney(total)), true)
end

local function marketCancel(player, offerId)
	ensureTables()
	local offer = readAll("SELECT `id`, `itemid`, `count`, `special`, `name` FROM `pkd_market_offers` WHERE `id` = " ..
		math.floor(tonumber(offerId) or 0) .. " AND `player_id` = " .. player:getGuid(),
		{id = "n", itemid = "n", count = "n", special = "s", name = "s"})[1]
	if not offer then
		return sendMessage(player, T(player, "market.gone"))
	end
	if not offerToLocker(offer, player:getGuid(), marketNote("cancelled")) then
		return sendMessage(player, T(player, "market.gone"))
	end
	sendMessage(player, T(player, "market.cancelled", offer.name), true)
	player:sendMarketOwnOffers()
end

local function isPokemonEntry(entry)
	return entry.itemid > 0 and entry.special:find("pokeName", 1, true) ~= nil
end

-- devuelve true si se ha recogido; false y "belt" si es un Pokemon y no hay hueco en el cinturon
local function takeOne(player, entry)
	if entry.itemid == 0 then
		db.query("DELETE FROM `pkd_market_locker` WHERE `id` = " .. entry.id)
		return true
	end
	local item
	if isPokemonEntry(entry) then
		-- nunca a la mochila
		local belt = player:getPokemonBelt()
		if not belt or belt:getEmptySlots() < 1 then
			return false, "belt"
		end
		item = belt:addItem(entry.itemid, entry.count)
	else
		item = player:addItem(entry.itemid, entry.count, false)
	end
	if not item then
		return false
	end
	if entry.special ~= "" then
		item:setAttribute(ITEM_ATTRIBUTE_SPECIAL, entry.special)
	end
	db.query("DELETE FROM `pkd_market_locker` WHERE `id` = " .. entry.id)
	return true
end

-- cartas a la vez: se guardan en el archivador y despues se borran de "Recibidos"
local function takeCards(player, entries)
	local ids = {}
	for _, entry in ipairs(entries) do
		local card = cardOf(entry.special)
		player:setTcgCount(card, player:getTcgCount(card) + entry.count)
		ids[#ids + 1] = entry.id
	end
	tcgSaveNow(player)
	if db.query("DELETE FROM `pkd_market_locker` WHERE `id` IN (" .. table.concat(ids, ", ") .. ")") then
		return true
	end
	for _, entry in ipairs(entries) do
		local card = cardOf(entry.special)
		player:setTcgCount(card, player:getTcgCount(card) - entry.count)
	end
	tcgSaveNow(player)
	return false
end

local function marketTake(player, which)
	ensureTables()
	local filter = which == "all" and "" or (" AND `id` = " .. math.floor(tonumber(which) or 0))
	local entries = readAll("SELECT `id`, `itemid`, `count`, `special`, `name` FROM `pkd_market_locker` WHERE `player_id` = " ..
		player:getGuid() .. filter .. " ORDER BY `created` ASC LIMIT 100", {id = "n", itemid = "n", count = "n", special = "s", name = "s"})
	local taken, failed, noBelt, pokemon = 0, 0, 0, false
	local cards = {}
	for _, entry in ipairs(entries) do
		local isCard = entry.special:sub(1, 4) == "tcg:"
		if isCard and cardOf(entry.special) then
			cards[#cards + 1] = entry
		end
		local ok, reason
		if not isCard then
			ok, reason = takeOne(player, entry)
		end
		if isCard then
			failed = failed + (cardOf(entry.special) and 0 or 1)
		elseif ok then
			if entry.itemid > 0 then
				taken = taken + 1
				pokemon = pokemon or isPokemonEntry(entry)
			end
		elseif reason == "belt" then
			noBelt = noBelt + 1
		else
			failed = failed + 1
		end
	end
	if taken > 0 then
		tcgSaveNow(player)
	end
	if #cards > 0 then
		if takeCards(player, cards) then
			taken = taken + #cards
		else
			failed = failed + #cards
		end
	end
	if pokemon then
		refreshPokemon(player)
	end
	player:sendMarketLocker()
	if noBelt > 0 or failed > 0 then
		local text = T(player, "market.taken_some", taken)
		if noBelt > 0 then
			text = text .. T(player, "market.belt_full", noBelt)
		end
		if failed > 0 then
			text = text .. T(player, "market.no_room", failed)
		end
		sendMessage(player, text)
	elseif taken > 0 then
		sendMessage(player, T(player, taken == 1 and "market.took_one" or "market.took_many", taken), true)
	end
end

-- ===================== Maquina y taquilla (actions/scripts/poke/market.lua) =====================
function Player.openPokeMarket(self, position, locker)
	ensureTables()
	usedMachines[self:getGuid()] = position
	if locker then
		self:sendMarketLocker()
	else
		self:sendMarketList("todo", 1, "")
	end
end

-- ===================== Peticiones del cliente =====================
function onPokeMarketRequest(player, param)
	ensureTables()
	local words = {}
	for word in (param or ""):gmatch("%S+") do
		words[#words + 1] = word
	end
	local action = (words[1] or ""):lower()
	if action ~= "list" and action ~= "mine" and action ~= "locker" and not nearShop(player) then
		send(player, "away", {clean(T(player, "market.only_shop"))})
		return
	end
	if action == "open" or action == "list" then
		player:sendMarketList(words[2], words[3], table.concat(words, " ", 4))
	elseif action == "buy" then
		marketBuy(player, words[2], words[3])
		player:sendMarketList(words[4], words[5], table.concat(words, " ", 6))
	elseif action == "inv" then
		player:sendMarketInventory()
	elseif action == "drag" then
		marketDrag(player, words[2], words[3])
	elseif action == "sell" then
		marketSell(player, tonumber(words[2]), words[3], words[4])
	elseif action == "mine" then
		player:sendMarketOwnOffers()
	elseif action == "cancel" then
		marketCancel(player, words[2])
	elseif action == "locker" then
		player:sendMarketLocker()
	elseif action == "take" then
		marketTake(player, words[2])
	end
end

-- ===================== Para las apuestas de cartas (lib/core/tcgbets.lua) =====================
pokeMarketEnsureTables = ensureTables
pokeMarketSellable = sellableItems   -- (player) -> {itemid, count, special, name, category, icon}
pokeMarketFind = findItem            -- (player, itemid, special, count) -> objeto o nil
pokeMarketInfo = pokemonInfo         -- (player, itemid, special) -> ficha
