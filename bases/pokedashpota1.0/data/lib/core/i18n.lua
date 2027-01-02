-- Idiomas: cada jugador lee el juego en el suyo (es, pt, en).
--
-- * Los textos estan en data/lang/<zona>.lua: i18nAdd("zona.clave", español, portugues, ingles).
--   Se escriben en UTF-8 y aqui se pasan a la codificacion del cliente (latin-1).
-- * Para usarlos: T(player, "zona.clave", ...) (los ... van a string.format).
-- * Datos de la historia que ya estan en español en lib/core/progression.lua (misiones, medallas, ciudades):
--   solo se traducen al portugues y al ingles (data/lang/tasks.lua) con i18nTask e i18nPhrase, y se leen
--   con TTask(player, mision, campo) y TPhrase(player, "texto en español").
-- * El idioma lo elige el jugador en el cliente (pantalla de entrada) y llega con la orden oculta
--   "pkdlang es" (modules/client_locales) o con el opcode de idioma. Tambien vale decir "!idioma pt".
-- * Al anadir textos: python tools/i18n_check.py
-- * Los nombres de Pokemon y de ataques se quedan en ingles.

LANGUAGES = {es = 1, pt = 2, en = 3}
DEFAULT_LANGUAGE = "es"
STORAGE_LANGUAGE = 5200020

i18nTexts = {}

-- de UTF-8 a latin-1 (las letras acentuadas son dos bytes que empiezan por 194 o 195)
local function latin1(text)
	return (text:gsub("([\194\195])([\128-\191])", function(lead, tail)
		return string.char((lead:byte() - 192) * 64 + tail:byte() - 128)
	end))
end

function i18nAdd(key, es, pt, en)
	i18nTexts[key] = {latin1(es), latin1(pt), latin1(en)}
end

i18nTasks = {}   -- [id] = {pt = {titulo, texto, premio}, en = {...}}
i18nPhrases = {} -- ["texto en español"] = {pt = ..., en = ...}

local TASK_FIELDS = {title = 1, text = 2, rewardText = 3}

function i18nTask(id, pt, en)
	for _, texts in ipairs({pt, en}) do
		for i, text in ipairs(texts) do
			texts[i] = latin1(text)
		end
	end
	i18nTasks[id] = {pt = pt, en = en}
end

function i18nPhrase(es, pt, en)
	i18nPhrases[latin1(es)] = {pt = latin1(pt), en = latin1(en)}
end

-- campo ("title", "text" o "rewardText") de una mision en el idioma del jugador
function TTask(player, task, field)
	local texts = i18nTasks[task.id]
	local translated = texts and player and texts[player:getLanguage()]
	return translated and translated[TASK_FIELDS[field]] or task[field]
end

-- texto en español traducido; si no esta en la lista, se queda como esta
function TPhrase(player, es)
	local texts = i18nPhrases[es]
	return texts and player and texts[player:getLanguage()] or es
end

-- tildes y enyes del español de la historia (progression.lua esta escrito sin ellas): data/lang/tildes.lua
function i18nTaskEs(id, title, text, rewardText)
	i18nTasks[id] = i18nTasks[id] or {}
	i18nTasks[id].es = {latin1(title), latin1(text), rewardText and latin1(rewardText)}
end

function i18nPhraseEs(plain, accented)
	i18nPhrases[plain] = i18nPhrases[plain] or {}
	i18nPhrases[plain].es = latin1(accented)
end

i18nItems = {} -- ["nombre en items.xml"] = {es = ..., pt = ...}. El nombre real no se toca: el botin lo usa.
i18nTowns = {} -- ["viridian"] = {es = ..., pt = ..., en = ...}

function i18nItem(name, es, pt)
	i18nItems[name] = {es = latin1(es), pt = latin1(pt)}
end

function i18nTown(key, es, pt, en)
	i18nTowns[key] = {es = latin1(es), pt = latin1(pt), en = latin1(en)}
end

-- nombre de un objeto para ensenarlo; sin traduccion, el de items.xml
function TItem(player, name)
	local texts = i18nItems[tostring(name):lower()]
	return texts and player and texts[player:getLanguage()] or name
end

-- nombre de una ciudad del mapa ("Viridian") para ensenarlo
function TTown(player, name)
	local lower = tostring(name):lower()
	for key, texts in pairs(i18nTowns) do
		if lower:find(key, 1, true) then
			return player and texts[player:getLanguage()] or name
		end
	end
	return name
end

function Player.getLanguage(self)
	local stored = self:getStorageValue(STORAGE_LANGUAGE)
	for code, index in pairs(LANGUAGES) do
		if index == stored then
			return code
		end
	end
	return DEFAULT_LANGUAGE
end

-- devuelve true si ha cambiado
function Player.setLanguage(self, code)
	if not LANGUAGES[code] or self:getStorageValue(STORAGE_LANGUAGE) == LANGUAGES[code] then
		return false
	end
	self:setStorageValue(STORAGE_LANGUAGE, LANGUAGES[code])
	-- el panel de tareas y la marca del siguiente gimnasio ya se habian enviado en el idioma anterior
	if self.sendTasks then
		self:sendTasks()
	end
	if self.sendNextGym then
		self:sendNextGym()
	end
	return true
end

-- texto en el idioma del jugador. Si falta la clave se ve la propia clave (y lo avisa tools/i18n_check.py)
function T(player, key, ...)
	local entry = i18nTexts[key]
	if not entry then
		print("WARNING! Falta el texto " .. tostring(key))
		return key
	end
	local text = entry[LANGUAGES[player and player:getLanguage() or DEFAULT_LANGUAGE]]
	if select("#", ...) > 0 then
		return string.format(text, ...)
	end
	return text
end

-- aviso a todos los conectados, cada uno en su idioma
function i18nBroadcast(key, ...)
	for _, player in ipairs(Game.getPlayers()) do
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, key, ...))
	end
end

dofile("data/lang/pc.lua")
dofile("data/lang/oak.lua")
dofile("data/lang/story.lua")
dofile("data/lang/gyms.lua")
dofile("data/lang/tasks.lua")
dofile("data/lang/systems.lua")
dofile("data/lang/npcs.lua")
dofile("data/lang/misc.lua")
dofile("data/lang/lootbag.lua")
dofile("data/lang/pokebar.lua")
dofile("data/lang/professions.lua")
dofile("data/lang/profrunes.lua")
dofile("data/lang/johto.lua")
dofile("data/lang/cards.lua")
dofile("data/lang/tcgduel.lua")
dofile("data/lang/daily.lua")
dofile("data/lang/tournament.lua")
dofile("data/lang/intro.lua")
dofile("data/lang/tren.lua")
dofile("data/lang/items.lua")
dofile("data/lang/tildes.lua")
dofile("data/lang/guaridas.lua")
dofile("data/lang/retos.lua")
dofile("data/lang/hondas.lua")
dofile("data/lang/veta.lua")
dofile("data/lang/atlan.lua")
dofile("data/lang/vecinos.lua")
dofile("data/lang/primavera.lua")
dofile("data/lang/raids.lua")
