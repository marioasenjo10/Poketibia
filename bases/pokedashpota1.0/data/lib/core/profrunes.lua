-- La habilidad de cada profesion. No son objetos: son casillas fijas de la barra de abajo
-- (cliente: game_inventory/professionbar.lua), con N por defecto (se cambian en Ctrl+K). El cliente manda
-- "pkdrune <casilla>" y el servidor le envia las casillas y sus recargas (opcode 95).
-- * Druid (una sola casilla, decision de Mario): a la vez cura en area y paraliza, con una sola recarga.
--   La cura da un 25 % de la vida maxima a los Pokemon de jugadores de alrededor (el circulo de Soft-Boiled,
--   hasta 3 casillas), centrada en tu Pokemon, o en ti si no lo tienes fuera. La Paralysis frena un 75 % durante
--   6 s al salvaje que tengas marcado (puede seguir atacando). Si solo se puede una de las dos, se hace esa.
-- * Knight, invulnerabilidad: tu Pokemon no recibe dano durante 3 s.
-- * Hunter, ataque: quita al salvaje marcado el 15 % de su vida maxima, sin tipos ni defensas (pide Pokemon fuera).
-- * Explorer, celeridad: tu y tu Pokemon vais un 30 % mas rapido durante 10 s.
-- * Catcher, elixir shiny: los shinies cerca de ti pasan del 3 % al 4 % durante 10 min (cada 60 min).
-- Contra los legendarios de grupo (lib/core/raidbosses.lua) cambian: el Knight ademas los provoca, la cura del Druid
-- vuelve antes y el golpe del Hunter quita mucho menos.
-- Ninguna vale en gimnasios, la Liga ni combates con entrenadores.
-- El dano y la invulnerabilidad se aplican en creaturescripts/scripts/monsterhealthchange.lua.

OPCODE_PROFESSION_BAR = 95

-- en el orden de las casillas
PROFESSION_ABILITIES = {
	Druid = {"druid"},
	Knight = {"shield"},
	Hunter = {"strike"},
	Explorer = {"haste"},
	Catcher = {"elixir"},
}
-- los objetos de la primera version (1/12): se retiran de la mochila al entrar
PROFESSION_OLD_ITEMS = {2269, 2278, 2279, 2308, 2277, 7440}

DRUID_HEAL_PART = 0.25
DRUID_HEAL_RADIUS = 3
DRUID_PARALYZE_SLOW = 0.75
DRUID_PARALYZE_MS = 6000
KNIGHT_SHIELD_MS = 3000
HUNTER_STRIKE_PART = 0.15
EXPLORER_SPEED_PART = 0.3
EXPLORER_SPEED_MS = 10000
CATCHER_ELIXIR_BONUS = 1 -- puntos de % de shiny
CATCHER_ELIXIR_SECONDS = 10 * 60
RUNE_RANGE = {x = 7, y = 5} -- las que se lanzan sobre un salvaje
CATCHER_ELIXIR_UNTIL_STORAGE = 91877

-- recarga en segundos y storage del ultimo uso (en storage: asi no se salta saliendo y entrando)
local COOLDOWN = {
	druid = {30, 91871},
	shield = {30, 91873},
	strike = {30, 91874},
	haste = {30, 91875},
	elixir = {60 * 60, 91876},
}

local PARALYZE_EFFECT = 205 -- el de Stun Spore
local HASTE_SUBID = 77 -- para no pisar otras subidas de velocidad

local shields = {} -- id del Pokemon -> hasta cuando (ms)
local strikeTarget -- id del salvaje al que esta pegando la runa del Hunter

local function abilitiesOf(player)
	for profession, list in pairs(PROFESSION_ABILITIES) do
		if hasProfession(player, profession) then
			return profession, list
		end
	end
	return nil, {}
end

local function waitFor(player, ability)
	return math.max(0, player:getStorageValue(COOLDOWN[ability][2]) + COOLDOWN[ability][1] - os.time())
end

-- "Profesion|habilidad:quedan:recarga;..." (vacio sin profesion)
function Player.sendProfessionBar(self)
	if not self:isUsingOtClient() then
		return
	end
	local profession, list = abilitiesOf(self)
	local slots = {}
	for _, ability in ipairs(list) do
		slots[#slots + 1] = ability .. ":" .. waitFor(self, ability) .. ":" .. COOLDOWN[ability][1]
	end
	self:sendExtendedOpcode(OPCODE_PROFESSION_BAR, (profession or "") .. "|" .. table.concat(slots, ";"))
end

-- al entrar y al elegir profesion: retira los objetos antiguos y manda las casillas
function professionBarRefresh(player)
	for _, id in ipairs(PROFESSION_OLD_ITEMS) do
		local count = player:getItemCount(id)
		if count > 0 then
			player:removeItem(id, count)
		end
	end
	player:sendProfessionBar()
	-- otra vez al poco, por si el cliente aun no estaba listo
	addEvent(function(playerId)
		local p = Player(playerId)
		if p then
			p:sendProfessionBar()
		end
	end, 2000, player:getId())
end

function isRuneShielded(creature)
	local untilMs = shields[creature:getId()]
	if not untilMs then
		return false
	end
	if os.mtime() >= untilMs then
		shields[creature:getId()] = nil
		return false
	end
	return true
end

function isRuneStrike(creature)
	return strikeTarget ~= nil and creature:getId() == strikeTarget
end

-- puntos de % de shiny que suma el elixir de ese Catcher ahora mismo
function catcherElixirBonus(player)
	return player:getStorageValue(CATCHER_ELIXIR_UNTIL_STORAGE) > os.time() and CATCHER_ELIXIR_BONUS or 0
end

local function refuse(player, key, ...)
	player:sendCancelMessage(T(player, key, ...))
	player:getPosition():sendMagicEffect(CONST_ME_POFF)
	return false
end

local function inBattle(player)
	return player:isDuelingWithNpc() or player:isOnLeague()
end

-- el salvaje marcado si vale; si no, nil y la clave del aviso
local function checkWild(player, target)
	if type(target) ~= "userdata" and type(target) ~= "table" or not target.isCreature or not target:isCreature()
			or not target:isMonster() or target:getMaster() then
		return nil, "prof.rune.wild_only"
	end
	local from, to = player:getPosition(), target:getPosition()
	if from.z ~= to.z or math.abs(from.x - to.x) > RUNE_RANGE.x or math.abs(from.y - to.y) > RUNE_RANGE.y
			or not from:isSightClear(to) then
		return nil, "prof.rune.too_far"
	end
	return target
end

-- el salvaje sobre el que se lanza, o nil (y ya se ha avisado)
local function wildTarget(player, target)
	local wild, problem = checkWild(player, target)
	if not wild then
		refuse(player, problem)
	end
	return wild
end

local function ownSummon(player)
	local summon = player:getSummons()[1]
	if not summon then
		refuse(player, "prof.rune.need_pokemon")
	end
	return summon
end

-- cada efecto devuelve true si se ha usado (entonces empieza la recarga)
local effects = {}

-- cura a los aliados heridos de alrededor; devuelve cuantos
local function healAround(player)
	local summon = player:getSummons()[1]
	local center = (summon or player):getPosition()
	local radius = DRUID_HEAL_RADIUS
	local healed = 0
	for _, creature in ipairs(Game.getSpectators(center, false, false, radius, radius, radius, radius)) do
		local master = creature:isMonster() and creature:getMaster()
		local position = creature:getPosition()
		if master and master:isPlayer() and not inBattle(master)
				-- el circulo de Soft-Boiled: sin las esquinas
				and math.abs(position.x - center.x) + math.abs(position.y - center.y) <= radius + 1
				and creature:getHealth() < creature:getMaxHealth() then
			creature:addHealth(math.max(1, math.floor(creature:getMaxHealth() * DRUID_HEAL_PART)))
			position:sendMagicEffect(CONST_ME_MAGIC_GREEN)
			healed = healed + 1
		end
	end
	if healed > 0 then
		center:sendMagicEffect(CONST_ME_MAGIC_BLUE)
		player:sendTextMessage(MESSAGE_STATUS_SMALL, T(player, "prof.rune.healed", healed))
	end
	return healed
end

local function paralyzeWild(target)
	local condition = Condition(CONDITION_PARALYZE)
	condition:setParameter(CONDITION_PARAM_TICKS, DRUID_PARALYZE_MS)
	condition:setParameter(CONDITION_PARAM_SPEED, -math.floor(DRUID_PARALYZE_SLOW * target:getSpeed()))
	target:addCondition(condition)
	target:getPosition():sendMagicEffect(PARALYZE_EFFECT)
end

-- las dos cosas a la vez; si no hay a quien curar ni a quien frenar, no gasta la recarga
effects.druid = function(player, target)
	local healed = healAround(player)
	local wild, problem = checkWild(player, target)
	if wild then
		paralyzeWild(wild)
	end
	if healed == 0 and not wild then
		return refuse(player, problem == "prof.rune.too_far" and problem or "prof.rune.nothing")
	end
	return true
end

effects.shield = function(player, target)
	local summon = ownSummon(player)
	if not summon then
		return false
	end
	local id = summon:getId()
	shields[id] = os.mtime() + KNIGHT_SHIELD_MS
	-- un brillo cada segundo mientras dura
	local function glow(left)
		local creature = Creature(id)
		if creature then
			creature:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
			if left > 1 then
				addEvent(glow, 1000, left - 1)
			end
		end
	end
	glow(math.floor(KNIGHT_SHIELD_MS / 1000))
	local boss = nearRaidBoss(player, target)
	if boss then
		tauntRaidBoss(boss, summon)
		player:sendTextMessage(MESSAGE_STATUS_SMALL, T(player, "prof.rune.taunt", KNIGHT_SHIELD_MS / 1000, boss:getName(), RAID_TAUNT_MS / 1000))
	else
		player:sendTextMessage(MESSAGE_STATUS_SMALL, T(player, "prof.rune.shield", KNIGHT_SHIELD_MS / 1000))
	end
	return true
end

effects.strike = function(player, target)
	local summon = ownSummon(player)
	if not summon then
		return false
	end
	target = wildTarget(player, target)
	if not target then
		return false
	end
	local part = isRaidBoss(target) and RAID_STRIKE_PART or HUNTER_STRIKE_PART
	local damage = math.max(1, math.floor(target:getMaxHealth() * part))
	local position = target:getPosition()
	summon:getPosition():sendDistanceEffect(position, CONST_ANI_FIRE)
	-- pega tu Pokemon (la experiencia y el botin cuentan como siempre), sin pasar por la formula de dano
	strikeTarget = target:getId()
	doTargetCombatHealth(summon:getId(), target, COMBAT_PHYSICALDAMAGE, -damage, -damage, CONST_ME_FIREATTACK)
	strikeTarget = nil
	return true
end

effects.haste = function(player)
	local function haste(creature)
		local condition = Condition(CONDITION_HASTE)
		condition:setParameter(CONDITION_PARAM_SUBID, HASTE_SUBID)
		condition:setParameter(CONDITION_PARAM_TICKS, EXPLORER_SPEED_MS)
		condition:setParameter(CONDITION_PARAM_SPEED, math.floor(EXPLORER_SPEED_PART * creature:getSpeed()))
		creature:addCondition(condition)
		creature:getPosition():sendMagicEffect(CONST_ME_MAGIC_GREEN)
	end
	haste(player)
	local summon = player:getSummons()[1]
	if summon then
		haste(summon)
	end
	return true
end

effects.elixir = function(player)
	player:setStorageValue(CATCHER_ELIXIR_UNTIL_STORAGE, os.time() + CATCHER_ELIXIR_SECONDS)
	player:getPosition():sendMagicEffect(CONST_ME_MAGIC_GREEN)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(player, "prof.rune.elixir", CATCHER_ELIXIR_SECONDS / 60))
	return true
end

-- "pkdrune <casilla>": las que van sobre un salvaje usan el que el jugador tiene marcado
function useProfessionAbility(player, slot)
	local _, list = abilitiesOf(player)
	local ability = list[tonumber(slot) or 0]
	if not ability then
		return
	end
	if inBattle(player) then
		refuse(player, "prof.rune.not_here")
		return
	end
	local wait = waitFor(player, ability)
	if wait > 0 then
		if wait > 90 then
			refuse(player, "prof.rune.wait_long", math.ceil(wait / 60))
		else
			refuse(player, "prof.rune.wait", wait)
		end
		player:sendProfessionBar()
		return
	end
	if effects[ability](player, player:getTarget()) then
		local usedAt = os.time()
		if ability == "druid" and nearRaidBoss(player, player:getTarget()) then
			usedAt = usedAt - (COOLDOWN[ability][1] - RAID_DRUID_COOLDOWN) -- vuelve antes
		end
		player:setStorageValue(COOLDOWN[ability][2], usedAt)
		player:sendProfessionBar()
	end
end
