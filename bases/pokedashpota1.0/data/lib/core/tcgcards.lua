-- Cartas TCG (fase 1): archivador de cartas (objeto clave que da Oak), album por jugador y botin de los salvajes.
-- Las cartas no son objetos de la mochila: van directas al archivador (storages).
-- Datos de las cartas: tcgcards_data.lua (generado con tools/tcgdex/descargar-cartas.ps1 desde TCGdex).
-- Cliente: modules/game_tcgcards (album). Mensajes al cliente por el opcode 97.
--   all|n:c:b,...     cartas del album (numero de carta : copias : cuantas son ligadas)
--   set|n|c|b         una carta cambia
--   reveal|n|titulo|texto   escena de la carta dando vueltas (full art, especiales y la primera de cada legendario)
--   open              abrir la ventana del album (al usar el archivador)
-- El cliente pide cosas con comandos ocultos por el chat (talkaction "tcgalbum"):
--   tcgalbum abrir      -> manda el album entero

-- mientras no se hayan bajado, ese archivo trae la lista vacia y todo esto queda apagado
dofile('data/lib/core/tcgcards_data.lua')

-- ===================== Configuracion =====================
TCG_ENABLED = next(tcgCards) ~= nil
TCG_BINDER_ITEM = 10308        -- archivador de cartas: objeto clave en la casilla de la cabeza (barra de abajo: CARTAS)
TCG_OPCODE = 97                 -- el 92 es el de "mision completada" (progression.lua)
TCG_ALBUM_STORAGE = 97000      -- 97000 + numero de carta = copias en el album

-- Cartas ligadas: la primera de cada especie es segura y se queda para siempre con quien la consigue. Se juega, pero no se
-- vende, cambia ni apuesta (tcgFreeCopies, tcgbets.lua). Las demas copias son libres.
--   * al capturar por primera vez una especie: su carta normal (el inicial de Oak tambien da la suya)
--   * al derrotar por primera vez a un legendario, que no se puede capturar
--   * al capturar por primera vez un shiny: su full art o ilustracion; si no existe, una copia normal libre
TCG_BOUND_STORAGE = 97300      -- 97300 + numero de carta = copias ligadas (cuentan dentro de las del album)
TCG_SHINY_STORAGE = 97600      -- 97600 + especie = ya ha tenido el premio por capturar su shiny
tcgLegendaryDex = {[144] = true, [145] = true, [146] = true, [150] = true, [151] = true}

-- probabilidad (%) de que un salvaje suelte la carta normal de su especie, segun su rareza
tcgDropChance = {
	common = 3,
	uncommon = 2,
	rare = 1,
	double = 0.5,   -- cartas ex
	other = 0.5,
}
-- un shiny salvaje suelta como mucho una carta. La ilustracion especial cae lo mismo que su orbe de evolucion
-- (shinyEvoTierChance, shinyevolution.lua); los legendarios no tienen orbe y usan el valor "legendary"
tcgShinyNormalChance = 10
tcgShinyArtChance = 0.5          -- full art o ilustracion

-- ===================== Datos =====================
tcgCardsByDex = {}       -- dex -> {numeros de carta}
tcgRegularByDex = {}     -- dex -> numero de su carta normal (la primera de la coleccion)

local function normalizeRarity(rarity)
	local r = (rarity or ""):lower()
	r = r:gsub("[\128-\255]+", "")
	if r:find("doble") or r:find("double") then return "double" end
	if r:find("ilustr") or r:find("illustr") or r:find("hiper") or r:find("hper") or r:find("hyper") or r:find("ultra") or r:find("secret") or r:find("special") or r:find("especial") then return "special" end
	if r:find("poco") or r:find("uncommon") or r:find("infrecuente") then return "uncommon" end
	if r:find("com") then return "common" end
	if r:find("rar") then return "rare" end
	return "other"
end

tcgArtByDex = {}         -- dex -> su full art o ilustracion
tcgSpecialByDex = {}     -- dex -> su ilustracion especial (o dorada)

for n, card in pairs(tcgCards or {}) do
	card.n = n
	card.rarityKey = normalizeRarity(card.rarity)
	if card.rarityKey == "special" then
		local r = card.rarity:lower():gsub("[\128-\255]+", "")
		card.artKey = (r:find("especial") or r:find("special") or r:find("hiper") or r:find("hper") or r:find("hyper")) and "special" or "art"
		if card.dex and card.dex > 0 then
			(card.artKey == "special" and tcgSpecialByDex or tcgArtByDex)[card.dex] = n
		end
	end
	if card.dex and card.dex > 0 then
		tcgCardsByDex[card.dex] = tcgCardsByDex[card.dex] or {}
		table.insert(tcgCardsByDex[card.dex], n)
		if not tcgRegularByDex[card.dex] or n < tcgRegularByDex[card.dex] then
			tcgRegularByDex[card.dex] = n
		end
	end
end

function tcgCardLabel(n)
	local card = tcgCards[n]
	if not card then
		return "carta desconocida"
	end
	return string.format("%s (%03d/%d)", card.name, n, tcgCardSet.official)
end

-- ===================== Archivador =====================
-- Igual que la bici (lib/core/bike.lua): fijo en su casilla, no se mueve, ni se vende, ni se pierde al morir.
function Player.hasTcgBinder(self)
	local item = self:getSlotItem(CONST_SLOT_HEAD)
	return item ~= nil and item:getId() == TCG_BINDER_ITEM
end

-- lo da Oak con el Pokemon inicial (progression.lua) y, a quien ya tenia Pokemon, al entrar (firstitems.lua)
function Player.ensureTcgBinder(self)
	if not TCG_ENABLED or self:hasTcgBinder() or progressionNeedsStarter(self) then
		return
	end
	local current = self:getSlotItem(CONST_SLOT_HEAD)
	if current then
		-- lo que ocupaba la casilla pasa a la mochila: primero se copia y solo si ha cabido se quita el original
		local backpack = self:getSlotItem(CONST_SLOT_BACKPACK)
		local copy = current:clone()
		if not copy or not backpack or backpack:addItemEx(copy) ~= RETURNVALUE_NOERROR then
			if copy then
				copy:remove()
			end
			self:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(self, "cards.no_room"))
			return
		end
		current:remove()
	end
	local item = self:addItem(TCG_BINDER_ITEM, 1, false, 1, CONST_SLOT_HEAD)
	if not item then
		print("WARNING! Player " .. self:getName() .. " sin archivador de cartas.")
		return
	end
	item:setAttribute(ITEM_ATTRIBUTE_DESCRIPTION, T(self, "cards.binder_look"))
	self:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(self, "cards.binder"))
end

-- ===================== Album =====================
function Player.getTcgCount(self, n)
	return math.max(0, self:getStorageValue(TCG_ALBUM_STORAGE + n))
end

-- copias ligadas al jugador (estan incluidas en getTcgCount)
function Player.getTcgBound(self, n)
	return math.max(0, self:getStorageValue(TCG_BOUND_STORAGE + n))
end

local function sendTcg(player, text)
	player:sendExtendedOpcode(TCG_OPCODE, text)
end

function Player.setTcgCount(self, n, count)
	self:setStorageValue(TCG_ALBUM_STORAGE + n, math.max(0, count))
	sendTcg(self, "set|" .. n .. "|" .. math.max(0, count) .. "|" .. self:getTcgBound(n))
end

function Player.sendTcgAlbum(self)
	local parts = {}
	for n in pairs(tcgCards) do
		local count = self:getTcgCount(n)
		if count > 0 then
			parts[#parts + 1] = n .. ":" .. count .. ":" .. self:getTcgBound(n)
		end
	end
	sendTcg(self, "all|" .. table.concat(parts, ","))
end

function Player.getTcgCollected(self)
	local owned = 0
	for n in pairs(tcgCards) do
		if self:getTcgCount(n) > 0 then
			owned = owned + 1
		end
	end
	return owned
end

-- mete una carta en el archivador del jugador
function tcgAddCard(player, n, silent)
	if not tcgCards[n] then
		return false
	end
	local count = player:getTcgCount(n) + 1
	player:setTcgCount(n, count)
	if not silent then
		if count == 1 then
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "cards.new", tcgCardLabel(n), player:getTcgCollected(), tcgCardSet.total))
		else
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "cards.repeated", tcgCardLabel(n), count))
		end
	end
	return true
end

-- ===================== Cartas seguras (ligadas) =====================
-- da la carta ligada si aun no la tenia. Devuelve true si la ha dado
function tcgGiveBound(player, n)
	if not n or not tcgCards[n] or player:getTcgBound(n) > 0 then
		return false
	end
	player:setStorageValue(TCG_BOUND_STORAGE + n, 1)
	player:setTcgCount(n, player:getTcgCount(n) + 1)
	return true
end

-- la carta dando vueltas a pantalla completa (cliente: cardreveal.lua)
function tcgReveal(player, n)
	local card = tcgCards[n]
	if card then
		local title = card.artKey == "special" and "cards.reveal_special" or card.artKey == "art" and "cards.reveal_art" or "cards.reveal_legend"
		sendTcg(player, table.concat({"reveal", n, T(player, title), T(player, "cards.reveal_count", player:getTcgCollected(), tcgCardSet.total)}, "|"))
	end
end

-- premio por la primera captura de una especie (shiny o normal). Devuelve la carta dada y si es ligada
local function firstCatch(player, dex, shiny)
	if not shiny then
		local n = tcgRegularByDex[dex]
		return tcgGiveBound(player, n) and n or nil, true
	end
	if player:getStorageValue(TCG_SHINY_STORAGE + dex) > 0 or not tcgRegularByDex[dex] then
		return nil
	end
	player:setStorageValue(TCG_SHINY_STORAGE + dex, 1)
	local art = tcgArtByDex[dex]
	if art then
		return tcgGiveBound(player, art) and art or nil, true
	end
	tcgAddCard(player, tcgRegularByDex[dex], true)
	return tcgRegularByDex[dex], false
end

-- actions/scripts/poke/catch.lua (shiny: dex + 2000) y progression.lua (inicial)
-- quiet: solo en la consola (la captura ya ensena la carta con su aviso). Devuelve la carta dada, o nil
function tcgOnCatch(player, number, quiet)
	if not TCG_ENABLED then
		return
	end
	local shiny = number > 2000
	local n, bound = firstCatch(player, shiny and number - 2000 or number, shiny)
	if n then
		if tcgCards[n].artKey then
			tcgReveal(player, n)
		end
		player:sendTextMessage(quiet and MESSAGE_STATUS_CONSOLE_BLUE or MESSAGE_EVENT_ADVANCE, T(player, bound and "cards.bound" or "cards.new", tcgCardLabel(n), player:getTcgCollected(), tcgCardSet.total))
	end
	return n
end

-- al entrar: las cartas de lo que ya hubiera capturado antes de existir esto (y lo que se quedara a medias)
function tcgCheckOwnedCards(player)
	if not TCG_ENABLED then
		return
	end
	local given = 0
	for dex in pairs(tcgRegularByDex) do
		if player:getStorageValue(baseStorageCatches + dex) > 0 and firstCatch(player, dex, false) then
			given = given + 1
		end
		if player:getStorageValue(baseStorageCatches + 2000 + dex) > 0 and firstCatch(player, dex, true) then
			given = given + 1
		end
	end
	if given > 0 then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "cards.bound_many", given))
	end
end

function tcgOpenAlbum(player)
	player:sendTcgAlbum()
	player:sendTcgPacks()
	sendTcg(player, "open")
end

-- ===================== Botin de los salvajes =====================
local function isShinyName(name)
	return name:sub(1, 6):lower() == "shiny "
end

-- numero de Pokedex de una especie del juego (el shiny usa el de su especie normal)
local function getDexByName(name)
	local monsterType = MonsterType(name)
	local dex = monsterType and tonumber(monsterType:dexEntry()) or 0
	return dex > 0 and dex or nil
end

-- carta que suelta un shiny, o nil
function tcgShinyDrop(name, dex)
	local special = tcgLegendaryDex[dex] and shinyEvoTierChance.legendary or shinyEvoTierChance[shinyDropTierKey(name)] or 0
	local roll = math.random() * 100
	for _, option in ipairs({{tcgSpecialByDex[dex], special}, {tcgArtByDex[dex], tcgShinyArtChance}, {tcgRegularByDex[dex], tcgShinyNormalChance}}) do
		if option[1] then
			if roll < option[2] then
				return option[1]
			end
			roll = roll - option[2]
		end
	end
	return nil
end

-- llamada desde creaturescripts/scripts/corpseloot.lua cuando muere un salvaje con cuerpo
function tcgOnWildDeath(creature, player)
	if not TCG_ENABLED or not player or creature:getMaster() or not player:hasTcgBinder() or isRetoBoss(creature) then
		return
	end
	local name = creature:getName()
	local shiny = isShinyName(name)
	local dex = getDexByName(shiny and name:sub(7) or name)
	if not dex or not tcgRegularByDex[dex] then
		return
	end
	local n = tcgRegularByDex[dex]
	if shiny then
		n = tcgShinyDrop(name, dex)
	else
		if tcgLegendaryDex[dex] and tcgGiveBound(player, n) then
			player:getPosition():sendMagicEffect(CONST_ME_MAGIC_GREEN)
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "cards.bound", tcgCardLabel(n), player:getTcgCollected(), tcgCardSet.total))
			return
		end
		if math.random() * 100 >= (tcgDropChance[tcgCards[n].rarityKey] or tcgDropChance.other) then
			n = nil
		end
	end
	if not n then
		return
	end
	if tcgAddCard(player, n, true) then
		if tcgCards[n].artKey then
			tcgReveal(player, n)
		end
		player:getPosition():sendMagicEffect(CONST_ME_MAGIC_GREEN)
		local count = player:getTcgCount(n)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, count == 1
			and T(player, "cards.drop_new", name, tcgCardLabel(n), player:getTcgCollected(), tcgCardSet.total)
			or T(player, "cards.drop_repeated", name, tcgCardLabel(n), count))
	end
end

-- ha vencido a un legendario en su reto de grupo (retos.lua): a cada uno del equipo, aunque ya tuviera el premio de la semana.
-- La carta comun, segura la primera vez; ademas, siempre, la especial y la full art con su probabilidad de siempre
function tcgOnRetoWin(player, name)
	if not TCG_ENABLED or not player:hasTcgBinder() then
		return
	end
	local dex = getDexByName(name)
	local regular = dex and tcgRegularByDex[dex]
	if not regular then
		return -- de momento solo hay cartas de Kanto
	end
	local reveal, text
	if tcgGiveBound(player, regular) then
		reveal = regular
		text = T(player, "cards.bound", tcgCardLabel(regular), player:getTcgCollected(), tcgCardSet.total)
	elseif math.random() * 100 < (tcgDropChance[tcgCards[regular].rarityKey] or tcgDropChance.other) then
		tcgAddCard(player, regular, true)
		text = T(player, "cards.repeated", tcgCardLabel(regular), player:getTcgCount(regular))
	end
	for _, option in ipairs({{tcgSpecialByDex[dex], shinyEvoTierChance.legendary}, {tcgArtByDex[dex], tcgShinyArtChance}}) do
		if option[1] and math.random() * 100 < option[2] then
			tcgAddCard(player, option[1], true)
			reveal = option[1]
			text = T(player, "cards.drop_new", name, tcgCardLabel(reveal), player:getTcgCollected(), tcgCardSet.total)
			break
		end
	end
	if text then
		-- despues del aviso del premio, que sale a los 4 segundos
		addEvent(function(playerId)
			local winner = Player(playerId)
			if winner then
				winner:sendTextMessage(MESSAGE_EVENT_ADVANCE, text)
				if reveal then
					tcgReveal(winner, reveal)
				end
			end
		end, 7000, player:getId())
	end
end

-- los sobres estan en tcgpacks.lua

-- ===================== Comando oculto del cliente =====================
function tcgAlbumCommand(player, param)
	local cmd, rest = param:match("^(%S+)%s*(.*)$")
	if cmd == "abrir" then
		player:sendTcgAlbum()
		player:sendTcgPacks()
	elseif cmd == "sobre" then
		tcgOpenPack(player)
	elseif cmd then
		tcgDeckCommand(player, cmd, rest) -- barajas: tcgdecks.lua
	end
end
