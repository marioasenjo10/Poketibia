-- Premio por entrar cada dia. Cuenta los dias distintos que se entra en el mes (no hace falta que sean seguidos), una vez
-- por cuenta: lo recibe el primer personaje que entre ese dia. El dia 1 de cada mes se empieza de cero.
--
-- El dia se sella solo al entrar (o al cambiar de dia si se esta conectado). En una sola transaccion se apunta el dia y se
-- deja el premio pendiente: los sobres en pkd_tcg_packs (tcgpacks.lua) y los objetos en "Recibidos" del mercado.
--
-- Cliente (modules/game_dailyreward), opcode 99:
--   daily|abrir 1/0|dias sellados|mes|dias que faltan para el mes siguiente|sellado hoy 1/0
--   r|dia|sobres|dinero|id de cliente del objeto|cantidad|nombre del objeto
-- Orden oculta: premiodiario ver

OPCODE_DAILY = 99
DAILY_DAYS = 28

-- Premio de cada dia. Se pueden juntar varias cosas en el mismo:
--   packs = sobres de cartas    money = dinero    item = {id, cantidad}
-- PENDIENTE: los dias que no estan aqui solo se sellan. Falta decidir que dan.
dailyRewards = {
	[7] = {packs = 1},
	[14] = {packs = 1},
	[21] = {packs = 1},
	[28] = {packs = 1},
}

local function ready()
	if dailyReady then
		return true
	end
	pokeMarketEnsureTables()
	dailyReady = tcgPacksReadyNow() and db.query([[CREATE TABLE IF NOT EXISTS `pkd_daily` (
		`account_id` INT NOT NULL, `month` INT NOT NULL, `days` INT NOT NULL, `last_day` INT NOT NULL,
		PRIMARY KEY (`account_id`)
	) ENGINE=InnoDB DEFAULT CHARSET=utf8]]) and true or false
	return dailyReady
end

local function readRow(query, ...)
	local resultId = db.storeQuery(query)
	if not resultId then
		return nil
	end
	local row = {}
	for _, name in ipairs({...}) do row[name] = result.getNumber(resultId, name) end
	result.free(resultId)
	return row
end

-- cuenta, dias sellados este mes y si ya se ha sellado hoy
local function getState(player)
	local account = readRow("SELECT `account_id` FROM `players` WHERE `id` = " .. player:getGuid(), "account_id")
	if not account then
		return nil
	end
	local row = readRow("SELECT `month`, `days`, `last_day` FROM `pkd_daily` WHERE `account_id` = " .. account.account_id, "month", "days", "last_day")
	local month, today = tonumber(os.date("%Y%m", os.time())), tonumber(os.date("%Y%m%d", os.time()))
	return account.account_id, row and row.month == month and row.days or 0, row ~= nil and row.last_day == today, month, today
end

local function sendDaily(player, open, days, month, stamped)
	local date = os.date("*t", os.time())
	local nextMonth = os.time({year = date.year, month = date.month + 1, day = 1, hour = 0})
	local out = {table.concat({"daily", open and 1 or 0, days, month % 100, math.max(1, math.ceil((nextMonth - os.time()) / 86400)), stamped and 1 or 0}, "|")}
	for day = 1, DAILY_DAYS do
		local reward = dailyRewards[day]
		if reward then
			local item = reward.item and ItemType(reward.item[1])
			out[#out + 1] = table.concat({"r", day, reward.packs or 0, reward.money or 0, item and item:getClientId() or 0,
				reward.item and reward.item[2] or 0, item and item:getName():gsub("|", " ") or ""}, "|")
		end
	end
	player:sendExtendedOpcode(OPCODE_DAILY, table.concat(out, "\n"))
end

-- sella el dia si toca. Devuelve el dia sellado, o nil
local function stamp(player)
	local account, days, done, month, today = getState(player)
	if not account or done or days >= DAILY_DAYS then
		return nil
	end
	local day = days + 1
	local reward = dailyRewards[day] or {}
	if not db.query("START TRANSACTION") then
		return nil
	end
	local ok = db.query("INSERT INTO `pkd_daily` (`account_id`, `month`, `days`, `last_day`) VALUES (" .. account .. ", " .. month .. ", " .. day .. ", " .. today ..
		") ON DUPLICATE KEY UPDATE `month` = VALUES(`month`), `days` = VALUES(`days`), `last_day` = VALUES(`last_day`)")
	if ok and reward.packs then
		-- rango 0: no viene de las clasificatorias
		ok = db.query("INSERT INTO `pkd_tcg_packs` (`player_id`, `count`, `rank`, `created`) VALUES (" .. player:getGuid() .. ", " .. reward.packs .. ", 0, " .. os.time() .. ")")
	end
	if ok and reward.item then
		ok = db.query("INSERT INTO `pkd_market_locker` (`player_id`, `itemid`, `count`, `special`, `name`, `reason`, `created`) VALUES (" .. player:getGuid() .. ", " ..
			reward.item[1] .. ", " .. reward.item[2] .. ", '', " .. db.escapeString(ItemType(reward.item[1]):getName()) .. ", " .. db.escapeString("~daily") .. ", " .. os.time() .. ")")
	end
	if not ok or not db.query("COMMIT") then
		db.query("ROLLBACK")
		return nil
	end
	if reward.packs then
		tcgDeliverPacks(player)
	end
	if reward.money then
		player:addMoney(reward.money)
		tcgSaveNow(player)
	end
	return day
end

-- open: abrir la ventana si se acaba de sellar un dia
function dailyCheck(player, open)
	if not ready() or progressionNeedsStarter(player) then
		return
	end
	local day = stamp(player)
	if day then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "daily.stamped", day))
		local _, days, _, month = getState(player)
		sendDaily(player, open, days, month, true)
	end
end

local function dailyTimer()
	for _, player in ipairs(Game.getPlayers()) do
		dailyCheck(player, false)
	end
	addEvent(dailyTimer, 5 * 60 * 1000)
end

-- creaturescripts/scripts/login.lua
function dailyOnLogin(player)
	if not dailyTimerOn then
		dailyTimerOn = true -- global: un /reload no pone otro reloj
		addEvent(dailyTimer, 5 * 60 * 1000)
	end
	-- un poco despues: el cliente todavia esta cargando
	addEvent(function(id)
		local online = Player(id)
		if online then dailyCheck(online, true) end
	end, 3000, player:getId())
end

-- talkactions/scripts/dailyreward.lua
function dailyCommand(player)
	if not ready() then
		return
	end
	dailyCheck(player, false)
	local account, days, done, month = getState(player)
	if account then
		sendDaily(player, true, days, month, done)
	end
end
