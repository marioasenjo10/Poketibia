-- Botin: la bolsa del autoloot. Cliente: modules/game_loot.
--
-- No guarda objetos sino CANTIDADES (numero de objeto y cuantos), asi que no hay montones de 100 ni limite de
-- capacidad. Se guarda en valores del jugador (storage), que el servidor graba A LA VEZ que la mochila: si se cae,
-- no se duplica ni se pierde nada. Se conserva al morir.
-- Solo entran objetos "lisos". Los que llevan datos propios (Pokemon, runas, orbes compartidos de antes...) y las
-- mochilas van a la mochila como siempre.
--
-- Cliente -> servidor: talkaction "pkdloot ..." (solo desde un clic o una tecla)
--   open <pagina> [busqueda]   take <idObjeto> <cantidad> <pagina> [busqueda]   auto <pagina> [busqueda]
-- Servidor -> cliente (opcode 94), primera linea "tipo|...":
--   list|pagina|paginas|distintos|autoloot(0/1)|busqueda   y una linea por objeto "id|idCliente|cantidad|nombre"
--   msg|1 o 0|texto        new|unidades recogidas (aviso en el boton)

OPCODE_LOOT_BAG = 94

lootBag = {
	slots = 1000,           -- objetos distintos (en la practica, sin limite)
	maxCount = 2000000000,  -- de cada uno
	page = 42,              -- casillas por pagina de la ventana
	maxStacks = 100,        -- montones que se sacan como mucho de una vez
}

-- BASE: casillas usadas como mucho; despues, por cada casilla, BASE + 2n el objeto y BASE + 2n + 1 la cantidad
local BASE = 7600000

local function top(player)
	return math.max(0, player:getStorageValue(BASE))
end

local function entry(player, slot)
	local id = player:getStorageValue(BASE + slot * 2)
	local count = player:getStorageValue(BASE + slot * 2 + 1)
	if id > 0 and count > 0 then
		return id, count
	end
	return nil
end

local function write(player, slot, id, count)
	if count > 0 then
		player:setStorageValue(BASE + slot * 2, id)
		player:setStorageValue(BASE + slot * 2 + 1, count)
	else
		player:setStorageValue(BASE + slot * 2, -1)
		player:setStorageValue(BASE + slot * 2 + 1, -1)
	end
end

-- casilla del objeto y cuantos hay; si no esta, la primera libre (o nil si no queda)
local function find(player, itemId)
	local free
	local last = top(player)
	for slot = 1, last do
		local id, count = entry(player, slot)
		if id == itemId then
			return slot, count
		elseif not id then
			free = free or slot
		end
	end
	if not free and last < lootBag.slots then
		free = last + 1
	end
	return free, 0
end

function lootBag.count(player, itemId)
	local _, count = find(player, itemId)
	return count
end

function lootBag.add(player, itemId, amount)
	if amount < 1 then
		return false
	end
	local slot, count = find(player, itemId)
	if not slot or count + amount > lootBag.maxCount then
		return false
	end
	write(player, slot, itemId, count + amount)
	if slot > top(player) then
		player:setStorageValue(BASE, slot)
	end
	return true
end

-- atributos que hacen unico a un objeto: con cualquiera de ellos no se guarda como cantidad
local OWN_DATA = {"ITEM_ATTRIBUTE_SPECIAL", "ITEM_ATTRIBUTE_ACTIONID", "ITEM_ATTRIBUTE_UNIQUEID", "ITEM_ATTRIBUTE_NAME",
	"ITEM_ATTRIBUTE_DESCRIPTION", "ITEM_ATTRIBUTE_TEXT", "ITEM_ATTRIBUTE_CHARGES", "ITEM_ATTRIBUTE_DURATION"}

function lootBag.accepts(item)
	if item:isContainer() or (item.isPokeball and item:isPokeball()) then
		return false
	end
	for _, name in ipairs(OWN_DATA) do
		local attribute = _G[name]
		if attribute and item:hasAttribute(attribute) then
			return false
		end
	end
	return true
end

-- Guarda en el Botin un objeto (el montón entero) y lo borra de donde estaba. false: se queda donde estaba.
function lootBag.deposit(player, item)
	if not lootBag.accepts(item) then
		return false
	end
	local id = item:getId()
	local amount = ItemType(id):isStackable() and math.max(1, item:getCount()) or 1
	if not lootBag.add(player, id, amount) then
		return false
	end
	if not item:remove() then
		local slot, count = find(player, id)
		write(player, slot, id, count - amount)
		return false
	end
	return true, amount
end

-- Pasa a la mochila hasta "amount" unidades. Devuelve cuantas han salido.
function lootBag.take(player, itemId, amount)
	local slot, count = find(player, itemId)
	if not slot or count < 1 then
		return 0
	end
	amount = math.min(math.floor(amount), count)
	local stackable = ItemType(itemId):isStackable()
	local moved, stacks = 0, 0
	while moved < amount and stacks < lootBag.maxStacks do
		local chunk = stackable and math.min(100, amount - moved) or 1
		local item = Game.createItem(itemId, chunk)
		if not item then
			break
		end
		-- sin permiso para dejarlo en el suelo: si no cabe, no se descuenta
		if player:addItemEx(item, false) ~= RETURNVALUE_NOERROR then
			item:remove()
			break
		end
		moved = moved + chunk
		stacks = stacks + 1
		write(player, slot, itemId, count - moved)
	end
	return moved
end

local function itemName(player, itemId)
	return (TItem(player, ItemType(itemId):getName()):gsub("[|\n\r]", " "))
end

-- todo lo que hay, ordenado por nombre (opcional: solo lo que contenga "search")
function lootBag.list(player, search)
	local rows = {}
	search = (search or ""):lower()
	for slot = 1, top(player) do
		local id, count = entry(player, slot)
		if id then
			local name = itemName(player, id)
			if search == "" or name:lower():find(search, 1, true) then
				rows[#rows + 1] = {id = id, count = count, name = name}
			end
		end
	end
	table.sort(rows, function(a, b)
		if a.name ~= b.name then return a.name < b.name end
		return a.id < b.id
	end)
	return rows
end

local function sendList(player, page, search)
	local rows = lootBag.list(player, search)
	local pages = math.max(1, math.ceil(#rows / lootBag.page))
	page = math.max(1, math.min(pages, math.floor(tonumber(page) or 1)))
	local lines = {table.concat({"list", page, pages, #rows, player:isAutoLooting() and 1 or 0, (search:gsub("[|\n\r]", " "))}, "|")}
	for i = (page - 1) * lootBag.page + 1, math.min(#rows, page * lootBag.page) do
		local row = rows[i]
		lines[#lines + 1] = table.concat({row.id, ItemType(row.id):getClientId(), row.count, row.name}, "|")
	end
	player:sendExtendedOpcode(OPCODE_LOOT_BAG, table.concat(lines, "\n"))
end

local function sendMessage(player, text, ok)
	player:sendExtendedOpcode(OPCODE_LOOT_BAG, "msg|" .. (ok and 1 or 0) .. "|" .. text)
end

-- aviso del boton: han entrado cosas nuevas
function lootBag.notify(player, amount)
	player:sendExtendedOpcode(OPCODE_LOOT_BAG, "new|" .. amount)
end

function onLootBagRequest(player, param)
	local action, rest = tostring(param):match("^(%a+)%s*(.*)$")
	if action == "open" then
		local page, search = rest:match("^(%d+)%s*(.*)$")
		sendList(player, page or 1, search or "")
	elseif action == "auto" then
		if player:isAutoLooting() then
			player:disableAutoLoot()
		else
			player:enableAutoLoot()
		end
		local page, search = rest:match("^(%d+)%s*(.*)$")
		sendList(player, page or 1, search or "")
	elseif action == "take" then
		local id, amount, page, search = rest:match("^(%d+)%s+(%d+)%s+(%d+)%s*(.*)$")
		id, amount = tonumber(id), tonumber(amount)
		if not id then
			return
		end
		-- en combate de gimnasio y en la Liga no se sacan cosas, como en el PC
		if player:isDuelingWithNpc() then
			sendMessage(player, T(player, "lootbag.in_duel"), false)
		elseif player:isOnLeague() then
			sendMessage(player, T(player, "lootbag.in_league"), false)
		elseif amount < 1 then
			sendMessage(player, T(player, "lootbag.bad_amount"), false)
		elseif lootBag.count(player, id) < 1 then
			sendMessage(player, T(player, "lootbag.gone"), false)
		else
			local wanted = math.min(amount, lootBag.count(player, id))
			local moved = lootBag.take(player, id, wanted)
			if moved < 1 then
				sendMessage(player, T(player, "lootbag.no_room"), false)
			elseif moved < wanted then
				sendMessage(player, T(player, "lootbag.partial", moved, itemName(player, id)), false)
			else
				sendMessage(player, T(player, "lootbag.taken", moved, itemName(player, id)), true)
			end
		end
		sendList(player, page or 1, search or "")
	end
end
