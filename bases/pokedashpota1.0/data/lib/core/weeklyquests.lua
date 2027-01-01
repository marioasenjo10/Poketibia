-- Quests semanales: las de cofre (y la Liga) se pueden repetir una vez por semana. El premio crece
-- con el nivel de la quest; la de nivel 100 (la Liga) es la referencia:
--   200.000 en el banco, ~1.000.000 de experiencia, 10 fragmentos runicos y 1 runa en blanco.
-- La Liga da materiales para leagueRunes runas (Mario, 1/12).
-- Los Pokemon de premio y los objetos especiales (cajas, bolsas) solo la primera vez. Las piedras,
-- como mucho weeklyStoneCap por cofre. Las monedas ya no se dan: va todo al banco.
-- Se usa en Player:giveQuestPrize (lib/core/newfunctions.lua) y en el campeon de la Liga (npc/scripts/blue.lua).

WEEKLY_SECONDS = 7 * 24 * 60 * 60

weeklyReward = {
	moneyPerLevel = 2000,       -- nivel 100 -> 200.000
	expLevels = 2,              -- experiencia = lo que pide subir este numero de niveles al nivel de la quest
	fragmentsPerLevel = 0.1,    -- nivel 100 -> 10 fragmentos
	blankRunes = 1,
	stoneCap = 3,
	leagueRunes = 5,
	leagueFirstWinMoney = 500000, -- solo la primera vez
}

-- Quests desactivadas (de momento ninguna): el cofre sale vacio. Los datos se quedan en la tabla
-- `quests` por si se recuperan; para activar una, borrar su linea.
disabledQuests = {
	-- ejemplo: punch = true,
}

-- quests de cofre que NO se repiten (son parte de la historia)
weeklyQuestExclude = {ceruleanCave = true, mewDungeon = true}

-- cofres de una sola vez, pero con el premio medido de las semanales: los de las Hondas (lib/core/hondas.lua)
function isOnceQuest(quest)
	local prize = quest.prizes and quest.prizes[1]
	return prize ~= nil and hondas ~= nil and hondas.chests[prize.uid] ~= nil
end

local COIN_NAMES = {["gold coin"] = true, ["platinum coin"] = true, ["crystal coin"] = true}

function isWeeklyQuest(key, quest)
	if weeklyQuestExclude[key] then
		return false
	end
	-- las de cofre: uid de premio entre 10200 y 10299
	for _, prize in ipairs(quest.prizes or {}) do
		local uid = tonumber(prize.uid) or 0
		if uid < 10200 or uid > 10299 then
			return false
		end
	end
	return true
end

-- cuando se puede volver a hacer (0 = ya)
function weeklyQuestWait(player, quest)
	local last = 0
	for _, prize in ipairs(quest.prizes) do
		last = math.max(last, player:getStorageValue(prize.uid))
	end
	-- valor antiguo (1 = hecha antes de existir las semanales): se puede repetir ya
	if last <= 1 then
		return 0
	end
	return math.max(0, last + WEEKLY_SECONDS - os.time())
end

function formatWait(seconds, player)
	local days = math.floor(seconds / 86400)
	local hours = math.floor((seconds % 86400) / 3600)
	if days > 0 then
		return T(player, "time.days", days, hours)
	end
	return T(player, "time.hours", hours, math.ceil((seconds % 3600) / 60))
end

local function formatNumber(n)
	local s = tostring(math.floor(n))
	return (s:reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.", ""))
end

-- objetos del premio de una quest semanal: piedras limitadas, sin monedas y lo especial solo la 1a vez
function weeklyFilterItems(items, firstTime)
	local result = {}
	for _, entry in ipairs(items or {}) do
		local name = tostring(entry.item):lower()
		if not COIN_NAMES[name] then
			if name:find("stone", 1, true) then
				result[#result + 1] = {item = entry.item, count = math.min(entry.count, weeklyReward.stoneCap)}
			elseif firstTime then
				result[#result + 1] = entry
			end
		end
	end
	return result
end

-- runes: materiales para esas runas (la Liga); sin ello, lo que toque por nivel
function giveWeeklyReward(player, level, title, runes, once)
	level = math.max(1, level)
	local money = math.floor(weeklyReward.moneyPerLevel * level)
	local exp = math.floor(getNeededExp(level + weeklyReward.expLevels) - getNeededExp(level))
	local fragments = math.max(1, math.floor(weeklyReward.fragmentsPerLevel * level + 0.5))
	local blanks = weeklyReward.blankRunes
	if runes then
		fragments, blanks = runes * RUNE_CRAFT_FRAGMENTS, runes
	end
	player:addMoney(money)
	player:addItem(RUNE_FRAGMENT_ID, fragments)
	player:addItem(RUNE_BLANK_ID, blanks)
	player:addExperience(exp, true)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, once and "once.reward" or "weekly.reward", title, formatNumber(money), formatNumber(exp), fragments, blanks, T(player, blanks == 1 and "weekly.blank_one" or "weekly.blank_many")))
end
