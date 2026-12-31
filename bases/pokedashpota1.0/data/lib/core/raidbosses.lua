-- Legendarios de grupo: pensados para un equipo con Knight (aguanta), Druid (cura) y los demas pegando.
-- Aqui va la lista y lo que cambia contra ellos en las habilidades de profesion (lib/core/profrunes.lua).
-- La fuerza de cada uno esta en su ficha (monster/Pokes1). Giratina (cripta) y los de los retos de grupo (retos.lua).

RAID_BOSSES = {["giratina"] = true, ["articuno"] = true, ["zapdos"] = true, ["moltres"] = true,
	["raikou"] = true, ["entei"] = true, ["suicune"] = true, ["mewtwo"] = true, ["mew"] = true, ["celebi"] = true, ["lugia"] = true, ["ho-oh"] = true} -- en minusculas

RAID_TAUNT_MS = 10000 -- Knight: el legendario ataca a su Pokemon durante este tiempo
RAID_DRUID_COOLDOWN = 12 -- Druid: segundos entre curas con el legendario cerca (lo normal son 30)
RAID_STRIKE_PART = 0.02 -- Hunter: parte de la vida que quita su golpe (lo normal es 0.15)
RAID_RANGE = {x = 9, y = 7} -- "cerca"

local TAUNT_TICK = 250
local taunts = {} -- id del legendario -> {summon = id, untilMs = hasta cuando}

function isRaidBoss(creature)
	return creature ~= nil and creature:isMonster() and not creature:getMaster()
			and RAID_BOSSES[creature:getName():lower()] == true
end

-- el legendario marcado o, si no, el mas cercano a la vista; nil si no hay
function nearRaidBoss(player, target)
	local origin = player:getPosition()
	if type(target) == "userdata" and target:isCreature() and isRaidBoss(target)
			and target:getPosition().z == origin.z and origin:isSightClear(target:getPosition()) then
		return target
	end
	local best, bestDistance
	for _, creature in ipairs(Game.getSpectators(origin, false, false, RAID_RANGE.x, RAID_RANGE.x, RAID_RANGE.y, RAID_RANGE.y)) do
		if isRaidBoss(creature) and origin:isSightClear(creature:getPosition()) then
			local distance = origin:getDistance(creature:getPosition())
			if not best or distance < bestDistance then
				best, bestDistance = creature, distance
			end
		end
	end
	return best
end

local function tauntTick(bossId, state)
	if taunts[bossId] ~= state then
		return -- otro Knight lo ha provocado despues
	end
	local boss, summon = Monster(bossId), Monster(state.summon)
	if not boss or not summon or summon:getHealth() <= 0 or os.mtime() >= state.untilMs then
		taunts[bossId] = nil
		return
	end
	local target = boss:getTarget()
	if not target or target:getId() ~= state.summon then
		boss:addTarget(summon)
		boss:selectTarget(summon)
	end
	addEvent(tauntTick, TAUNT_TICK, bossId, state)
end

-- obliga al legendario a atacar a "summon" durante RAID_TAUNT_MS
function tauntRaidBoss(boss, summon)
	if wakePassiveWild then
		wakePassiveWild(boss, summon)
	end
	local state = {summon = summon:getId(), untilMs = os.mtime() + RAID_TAUNT_MS}
	taunts[boss:getId()] = state
	boss:getPosition():sendMagicEffect(CONST_ME_STUN)
	tauntTick(boss:getId(), state)
end
