-- Salvajes pacificos: el que reaparece a la vista de un jugador no ataca a nadie y pasea por la
-- zona hasta que le atacan. (El ejecutable esta parcheado para que reaparezcan aunque haya alguien
-- mirando: tools/patch_respawn.py.) Se marca en Monster:onSpawn; despierta en Creature:onTargetCombat
-- y en monsterhealthchange.lua.

local VIEW_X, VIEW_Y = 9, 7      -- lo que ve un jugador: si aparece ahi dentro, sale pacifico
local FORGET_X, FORGET_Y = 15, 13 -- sin nadie a esta distancia vuelve a ser un salvaje normal
local TICK = 200
local WANDER_RADIUS = 3
local WANDER_MIN_TICKS, WANDER_MAX_TICKS = 6, 18 -- un paso cada 1,2 - 3,6 s

passiveWild = passiveWild or {}

-- especies que no atacan nunca primero, en todo el mapa (nombre en minusculas; vale tambien para su shiny).
-- furret: hay tres en el camino a Ciudad Celeste, dos de ellos juntos, y mataban a quien pasaba (Mario, 29/12)
wildNeverAttacksFirst = {furret = true}

function neverAttacksFirst(name)
	return wildNeverAttacksFirst[(name:lower():gsub("^shiny ", ""))] == true
end

local function playersAround(position, rangeX, rangeY)
	return Game.getSpectators(position, false, true, rangeX, rangeX, rangeY, rangeY)
end

function isSeenByAnyPlayer(position)
	return #playersAround(position, VIEW_X, VIEW_Y) > 0
end

local function isFreeTile(position)
	local tile = Tile(position)
	return tile and tile:getGround() and tile:getCreatureCount() == 0
			and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_BLOCKPATH)
			and not tile:hasFlag(TILESTATE_IMMOVABLEBLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE)
			and not tile:hasFlag(TILESTATE_TELEPORT) and not tile:hasFlag(TILESTATE_PROTECTIONZONE) or false
end

-- Al quitarle todos los objetivos, el motor deja al monstruo dormido (sin pensar) y addTarget no lo
-- despierta. Solo al moverse vuelve a buscar objetivos: un paso de ida y vuelta lo reactiva.
local NEIGHBOURS = {{0, -1}, {1, 0}, {0, 1}, {-1, 0}, {-1, -1}, {1, -1}, {1, 1}, {-1, 1}}

local function reactivate(monsterId, attackerId)
	local monster = Monster(monsterId)
	if not monster or passiveWild[monsterId] then
		return
	end
	local origin = monster:getPosition()
	for _, offset in ipairs(NEIGHBOURS) do
		local destination = Position(origin.x + offset[1], origin.y + offset[2], origin.z)
		if isFreeTile(destination) then
			monster:teleportTo(destination, true)
			monster:teleportTo(origin, true)
			break
		end
	end
	local attacker = attackerId and Creature(attackerId)
	if attacker then
		monster:addTarget(attacker)
		monster:selectTarget(attacker)
	end
end

local function wander(monster, state)
	state.wait = state.wait - 1
	if state.wait > 0 then
		return
	end
	state.wait = math.random(WANDER_MIN_TICKS, WANDER_MAX_TICKS)
	local direction = math.random(DIRECTION_NORTH, DIRECTION_WEST)
	local destination = monster:getPosition()
	destination:getNextPosition(direction)
	if math.abs(destination.x - state.home.x) <= WANDER_RADIUS and math.abs(destination.y - state.home.y) <= WANDER_RADIUS then
		if isFreeTile(destination) then
			monster:move(direction)
		end
	end
end

local function passiveTick(monsterId, state)
	if passiveWild[monsterId] ~= state then
		return
	end
	local monster = Monster(monsterId)
	if not monster then
		passiveWild[monsterId] = nil
		return
	end
	local players = playersAround(monster:getPosition(), FORGET_X, FORGET_Y)
	if #players == 0 and state.always then
		addEvent(passiveTick, 2000, monsterId, state)
		return
	end
	if #players == 0 then
		passiveWild[monsterId] = nil
		reactivate(monsterId)
		return
	end
	-- que no persiga a nadie: fuera de su lista de objetivos los jugadores y sus Pokemon
	if monster:getTarget() then
		monster:setTarget(nil)
		monster:setFollowCreature(nil)
	end
	for _, player in ipairs(players) do
		monster:removeTarget(player)
		for _, summon in ipairs(player:getSummons()) do
			monster:removeTarget(summon)
		end
	end
	wander(monster, state)
	addEvent(passiveTick, TICK, monsterId, state)
end

-- alrededores de Pueblo Paleta: un shiny no ataca nunca primero (mataba de dos golpes a quien empezaba)
local START_ZONE = {x = 705, y = 1190, range = 70}

function isStartZone(position)
	return math.abs(position.x - START_ZONE.x) <= START_ZONE.range and math.abs(position.y - START_ZONE.y) <= START_ZONE.range
end

-- always: sigue pacifico aunque se quede solo, hasta que le ataquen
function makeWildPassive(monster, always)
	local monsterId = monster:getId()
	local state = {always = always, home = monster:getPosition(), wait = math.random(WANDER_MIN_TICKS, WANDER_MAX_TICKS)}
	passiveWild[monsterId] = state
	passiveTick(monsterId, state)
end

-- en onSpawn el monstruo aun no esta en el mapa (ni tiene id): se busca justo despues
local function markSpawned(name, position, always)
	local newest
	for _, creature in ipairs(Game.getSpectators(position, false, false, 1, 1, 1, 1)) do
		if creature:isMonster() and not creature:getMaster() and creature:getName() == name
				and not passiveWild[creature:getId()]
				and (not newest or creature:getId() > newest:getId()) then
			newest = creature
		end
	end
	if newest then
		makeWildPassive(newest, always)
	end
end

function makeWildPassiveOnSpawn(name, position, always)
	addEvent(markSpawned, 1, name, Position(position.x, position.y, position.z), always)
end

local function isPlayerSide(creature)
	if not creature then
		return false
	end
	if creature:isPlayer() then
		return true
	end
	local master = creature:isMonster() and creature:getMaster()
	return master and master:isPlayer() or false
end

-- true si "attacker" es un salvaje pacifico (no puede atacar). Si es el jugador o su Pokemon quien
-- ataca a un pacifico, este despierta.
function passiveWildBlocksCombat(attacker, target)
	if attacker and passiveWild[attacker:getId()] then
		return true
	end
	if target then
		wakePassiveWild(target, attacker)
	end
	return false
end

-- los que no atacan nunca primero se calman cuando ya no queda ningun jugador cerca
local function calmDown(monsterId)
	local monster = Monster(monsterId)
	if not monster or passiveWild[monsterId] then
		return
	end
	if #playersAround(monster:getPosition(), FORGET_X, FORGET_Y) > 0 then
		addEvent(calmDown, 3000, monsterId)
		return
	end
	makeWildPassive(monster, true)
end

function wakePassiveWild(creature, attacker)
	local monsterId = creature:getId()
	if not passiveWild[monsterId] or not isPlayerSide(attacker) then
		return
	end
	if passiveWild[monsterId].always then
		addEvent(calmDown, 3000, monsterId)
	end
	passiveWild[monsterId] = nil
	-- un instante despues: se llega aqui en mitad del calculo del golpe y no conviene mover al monstruo ahi
	addEvent(reactivate, 1, monsterId, attacker:getId())
end

-- Pokemon de un Lider o del Alto Mando: pelea aunque su especie sea pacifica. Mr. Mime, Tangela, Slowbro...
-- llevan passive="1" y el motor no les deja elegir rival hasta que les pegan, asi que se quedaban quietos
-- junto a su entrenador. Se les da un toque de 1 de dano en nombre del Pokemon del jugador para despertarlos
local lastWake = {}
function makeTrainerPokemonFight(monster, summon)
	if not monster or not summon then
		return
	end
	local monsterId, now = monster:getId(), os.time()
	local target = monster:getTarget()
	local woken = lastWake[monsterId]
	if woken and target and target:getId() == summon:getId() then
		return
	end
	if not woken or now - woken >= 2 then
		lastWake = {[monsterId] = now}
		doTargetCombatHealth(summon:getId(), monsterId, COMBAT_PHYSICALDAMAGE, -1, -1, CONST_ME_NONE)
		if not Monster(monsterId) then
			return
		end
	end
	monster:addTarget(summon)
	monster:selectTarget(summon)
end
