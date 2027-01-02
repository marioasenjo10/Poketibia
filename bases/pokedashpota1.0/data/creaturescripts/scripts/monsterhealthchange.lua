local criticalProbability = 1
local blockedProbability = 1
-- Tabla de tipos (como en Pokemon): para cada tipo ATACANTE, contra que tipos defensores es
-- eficaz (strong), poco eficaz (weak) o no hace nada (immune). Con doble tipo se multiplica
-- por cada tipo del defensor (Agua contra Geodude, Roca/Tierra = x1.5 x1.5).
-- "earth" es el COMBAT_EARTHDAMAGE que el servidor usa para el veneno.
typeStrongMultiplier = 1.5
-- mega eficaz: los DOS tipos del defensor son debiles (Roca contra Charizard). No es 1,5 x 1,5 (Mario, 1/12)
typeDoubleStrongMultiplier = 3.0
-- poco eficaz: la mitad, como en los juegos (Mario, 1/12)
typeWeakMultiplier = 0.5
typeImmuneMultiplier = 0.0
-- dano de condiciones (sin atacante): fraccion del dano en bruto que se aplica en cada tick
conditionDamageFactor = 0.25
local racesStrength =
	{
		["normal"] = {strong = {}, weak = {"rock", "steel"}, immune = {"ghost"}},
		["fire"] = {strong = {"grass", "ice", "bug", "steel"}, weak = {"fire", "water", "rock", "dragon"}, immune = {}},
		["water"] = {strong = {"fire", "ground", "rock"}, weak = {"water", "grass", "dragon"}, immune = {}},
		["electric"] = {strong = {"water", "flying"}, weak = {"electric", "grass", "dragon"}, immune = {"ground"}},
		["grass"] = {strong = {"water", "ground", "rock"}, weak = {"fire", "grass", "poison", "flying", "bug", "dragon", "steel"}, immune = {}},
		["ice"] = {strong = {"grass", "ground", "flying", "dragon"}, weak = {"fire", "water", "ice", "steel"}, immune = {}},
		["fighting"] = {strong = {"normal", "ice", "rock", "dark", "steel"}, weak = {"poison", "flying", "psychic", "bug", "fairy"}, immune = {"ghost"}},
		["poison"] = {strong = {"grass", "fairy"}, weak = {"poison", "ground", "rock", "ghost"}, immune = {"steel"}},
		["ground"] = {strong = {"fire", "electric", "poison", "rock", "steel"}, weak = {"grass", "bug"}, immune = {"flying"}},
		["flying"] = {strong = {"grass", "fighting", "bug"}, weak = {"electric", "rock", "steel"}, immune = {}},
		["psychic"] = {strong = {"fighting", "poison"}, weak = {"psychic", "steel"}, immune = {"dark"}},
		["bug"] = {strong = {"grass", "psychic", "dark"}, weak = {"fire", "fighting", "poison", "flying", "ghost", "steel", "fairy"}, immune = {}},
		["rock"] = {strong = {"fire", "ice", "flying", "bug"}, weak = {"fighting", "ground", "steel"}, immune = {}},
		["ghost"] = {strong = {"psychic", "ghost"}, weak = {"dark"}, immune = {"normal"}},
		["dragon"] = {strong = {"dragon"}, weak = {"steel"}, immune = {"fairy"}},
		["dark"] = {strong = {"psychic", "ghost"}, weak = {"fighting", "dark", "fairy"}, immune = {}},
		["steel"] = {strong = {"ice", "rock", "fairy"}, weak = {"fire", "water", "electric", "steel"}, immune = {}},
		["fairy"] = {strong = {"fighting", "dragon", "dark"}, weak = {"fire", "poison", "steel"}, immune = {}},
	}
racesStrength["earth"] = racesStrength["poison"]

-- multiplicador de eficacia de un tipo de ataque contra los dos tipos del defensor
function getTypeEffectiveness(attackerRace, defenderRace, defenderRace2)
	local entry = racesStrength[attackerRace]
	if not entry then
		return 1.0
	end
	local multiplier = 1.0
	local weaknesses = 0
	for _, race in ipairs({defenderRace, defenderRace2}) do
		if race and race ~= "none" then
			if isInArray(entry.immune, race) then
				return typeImmuneMultiplier
			end
			if isInArray(entry.strong, race) then
				multiplier = multiplier * typeStrongMultiplier
				weaknesses = weaknesses + 1
			end
			if isInArray(entry.weak, race) then
				multiplier = multiplier * typeWeakMultiplier
			end
		end
	end
	if weaknesses == 2 then
		return typeDoubleStrongMultiplier
	end
	return multiplier
end

-- casillas que se ven desde el entrenador: 10 a los lados y 5 arriba y abajo
local SIGHT_X, SIGHT_Y = 10, 5
local function isOutOfSight(from, to)
	return math.abs(from.x - to.x) > SIGHT_X or math.abs(from.y - to.y) > SIGHT_Y
end

function onHealthChange(creature, attacker, primaryDamage, primaryType, secondaryDamage, secondaryType, origin)
	-- mientras evoluciona (unos 4 segundos) no recibe dano: si moria a mitad, la evolucion se quedaba colgada
	if creature:isMonster() and creature:getMaster() and creature:isEvolving() and primaryType ~= COMBAT_HEALING then
		return 0, primaryType, 0, secondaryType
	end
	-- entrada de una guarida: los salvajes de alrededor no hacen dano a quien esta hablando con el guarda ni a su Pokemon
	-- (ni dentro de las casas de Pueblo Primavera)
	if guaridaSafe and attacker and primaryType ~= COMBAT_HEALING and attacker:isMonster() and not attacker:getMaster()
		and (guaridaSafe(creature:getPosition()) or villageSafe(creature:getPosition())) and (creature:isPlayer() or creature:getMaster()) then
		return 0, primaryType, 0, secondaryType
	end
	-- surfeando el entrenador no tiene Pokemon fuera con que defenderse: los salvajes no le hacen dano.
	-- Para pelear en el agua, desde la orilla o en el fondo (lib/core/atlan.lua)
	if attacker and primaryType ~= COMBAT_HEALING and creature:isPlayer() and attacker:isMonster() and not attacker:getMaster()
		and (creature:isOnSurf() or atlanSafe(creature:getPosition())) then
		return 0, primaryType, 0, secondaryType
	end
	-- un salvaje que no cabe en la pantalla no hace dano al entrenador: caia sin ver quien le atacaba
	if attacker and primaryType ~= COMBAT_HEALING and creature:isPlayer() and attacker:isMonster() and not attacker:getMaster()
		and isOutOfSight(creature:getPosition(), attacker:getPosition()) then
		return 0, primaryType, 0, secondaryType
	end
	-- runas de profesion (lib/core/profrunes.lua): la invulnerabilidad del Knight y el golpe del Hunter,
	-- que quita justo su parte de vida sin pasar por la formula
	if isRuneShielded and primaryType ~= COMBAT_HEALING and isRuneShielded(creature) then
		return 0, primaryType, 0, secondaryType
	end
	-- retos de grupo (lib/core/retos.lua): legendario cubierto de hielo, y golpes que quitan una parte fija de la vida
	if isRetoShielded and primaryType ~= COMBAT_HEALING and isRetoShielded(creature) then
		Game.sendAnimatedText(creature:getPosition(), "ESCUDO", TEXTCOLOR_LIGHTGREY)
		return 0, primaryType, 0, secondaryType
	end
	if isRetoStrike and attacker and isRetoStrike(creature) then
		return primaryDamage, primaryType, secondaryDamage, secondaryType
	end
	if isRuneStrike and attacker and isRuneStrike(creature) then
		wakePassiveWild(creature, attacker)
		return primaryDamage, primaryType, secondaryDamage, secondaryType
	end
	if attacker then
		wakePassiveWild(creature, attacker)
	end

	if not attacker then
		-- dano de condiciones (veneno, leech seed, quemaduras...): llega sin atacante y se salta
		-- toda la formula de arriba, asi que se escala aqui para que no sea mas fuerte que un golpe
		if primaryType ~= COMBAT_HEALING and primaryDamage ~= 0 then
			primaryDamage = math.max(1, math.floor(math.abs(primaryDamage) * conditionDamageFactor)) * (primaryDamage < 0 and -1 or 1)
		end
		if secondaryType ~= COMBAT_HEALING and secondaryDamage ~= 0 then
			secondaryDamage = math.max(1, math.floor(math.abs(secondaryDamage) * conditionDamageFactor)) * (secondaryDamage < 0 and -1 or 1)
		end
		return primaryDamage, primaryType, secondaryDamage, secondaryType
	end
	if creature:isPlayer() and attacker:isMonster() and not attacker:getMaster() and #creature:getSummons() > 0 then
		return 0, primaryType, 0, secondaryType
	end
	if creature:isPlayer() or attacker:isPlayer() then
		local shinyMultiplier = attacker:isMonster() and getPokemonShinyStatMultiplier(attacker:getName()) or 1.0
		if primaryDamage then primaryDamage = math.floor(primaryDamage * shinyMultiplier * 0.08) end
		if secondaryDamage then secondaryDamage = math.floor(secondaryDamage * shinyMultiplier) end
		return primaryDamage, primaryType, secondaryDamage, secondaryType
	end

	local primaryTypeName = getCombatName(primaryType)
	local secondaryTypeName = getCombatName(secondaryType)

	local localDamageMultiplier = 1.0

	local masterLevel
	local summonLevel
	local summonBoost
	local summonLove

	if attacker:getMaster() and attacker:getMaster():isNpc() then
		masterLevel = 0
		summonLevel = attacker:getLevel()
		summonBoost = 0
		summonLove = 0
	else
		-- Los salvajes usan stats base de especie; solo los pokemon de jugador escalan por entrenador.
		masterLevel = attacker:isPokemon() and attacker:getMasterLevel() or 0
		summonLevel = attacker:getPowerLevel()
		summonBoost = attacker:getBoost()
		summonLove = attacker:getLove()
	end

	local formulaDamage = damageFormula(masterLevel, summonLevel, summonBoost, summonLove)
	if attacker:isPokemon() or attacker:getName():sub(1, 6):lower() == "shiny " then
		formulaDamage = formulaDamage * getPokemonShinyStatMultiplier(attacker:getName())
	end
	localDamageMultiplier = localDamageMultiplier * formulaDamage

	if secondaryTypeName == "physical" then
		local defenseDamping = (1-creature:getTotalDefense()/600)
		if defenseDamping <= 0.5 then 
			defenseDamping = 0.5
		elseif defenseDamping >= 1 then
			defenseDamping = 1
		end
		localDamageMultiplier = localDamageMultiplier * defenseDamping
	else
		if primaryTypeName ~= "physical" and creature:getTotalMagicDefense() > 0 then	
			local defenseDamping = (1-creature:getTotalMagicDefense()/600)
			if defenseDamping <= 0.5 then 
				defenseDamping = 0.5
			elseif defenseDamping >= 1 then
				defenseDamping = 1
			end
			localDamageMultiplier = localDamageMultiplier * defenseDamping
		end
	end

	local defenderMonsterType = MonsterType(creature:getName())
	local defenderRace = defenderMonsterType:getRaceName()
	local defenderRace2 = defenderMonsterType:getRace2Name()

	local effectiveness
	if primaryTypeName == "physical" then
		-- golpe basico (melee): no tiene tipo propio, asi que usa los del atacante y se queda
		-- con el mejor (Noctowl volador/normal contra planta = x1.5 por volador)
		effectiveness = 1.0
		local attackerType = attacker:isMonster() and MonsterType(attacker:getName())
		if attackerType then
			local best
			for _, race in ipairs({attackerType:getRaceName(), attackerType:getRace2Name()}) do
				if race and race ~= "none" and racesStrength[race] then
					local value = getTypeEffectiveness(race, defenderRace, defenderRace2)
					if not best or value > best then best = value end
				end
			end
			effectiveness = best or 1.0
		end
	else
		effectiveness = getTypeEffectiveness(primaryTypeName, defenderRace, defenderRace2)
	end
	if effectiveness <= 0 then
		Game.sendAnimatedText(creature:getPosition(), "INMUNE", TEXTCOLOR_LIGHTGREY)
		return 0, primaryType, 0, secondaryType
	end
	localDamageMultiplier = localDamageMultiplier * effectiveness

	-- equipos de gimnasio/NPC: dano extra configurado en el script del lider
	if gymSummonDamage and gymSummonDamage[attacker:getId()] then
		localDamageMultiplier = localDamageMultiplier * gymSummonDamage[attacker:getId()]
	end

	-- medallas: +5% de dano a los Pokemon del jugador de su tipo y +5% de aguante (lib/core/progression.lua)
	if getBadgeTypeBonus then
		if attacker:isPokemon() then
			local attackerType = MonsterType(attacker:getName())
			if attackerType then
				localDamageMultiplier = localDamageMultiplier *
					(1 + getBadgeTypeBonus(attacker:getMaster(), attackerType:getRaceName(), attackerType:getRace2Name()))
			end
		end
		if creature:isPokemon() then
			localDamageMultiplier = localDamageMultiplier /
				(1 + getBadgeTypeBonus(creature:getMaster(), defenderRace, defenderRace2))
		end
	end

	-- runas de la Pokeball (lib/core/runes.lua): ataque del que pega y defensa del que recibe
	local runeCrit = 0
	if getSummonRuneBonus then
		if attacker:isPokemon() then
			localDamageMultiplier = localDamageMultiplier * (1 + getSummonRuneBonus(attacker, "atk"))
			runeCrit = getSummonRuneBonus(attacker, "crit")
		end
		if creature:isPokemon() then
			localDamageMultiplier = localDamageMultiplier / (1 + getSummonRuneBonus(creature, "def"))
		end
	end

	if math.random(1, 100) <= criticalProbability + runeCrit then
		localDamageMultiplier = localDamageMultiplier * 1.5
		Game.sendAnimatedText(creature:getPosition(), "CRITICAL", TEXTCOLOR_RED)
	else
		if math.random(1, 100) <= blockedProbability then
			localDamageMultiplier = 0.0
			Game.sendAnimatedText(creature:getPosition(), "BLOCKED", TEXTCOLOR_LIGHTGREY)
		end
	end

	-- Hunter: el golpe basico no pasa por getTotalMeleeAttack, asi que su ventaja se aplica aqui. Solo al
	-- golpe del motor (ORIGIN_MELEE): los ataques ya la llevan en el ataque del Pokemon.
	if origin == ORIGIN_MELEE and attacker:isPokemon() and hasProfession(attacker:getMaster(), "Hunter") then
		localDamageMultiplier = localDamageMultiplier * hunterDamageBuff
	end
	-- Knight: menos dano de los salvajes y de los equipos de NPC (lideres, Liga)
	if not attacker:isPokemon() and creature:isPokemon() and hasProfession(creature:getMaster(), "Knight") then
		localDamageMultiplier = localDamageMultiplier * knightMonsterDamageFactor
	end

	if attacker:isPokemon() and creature:isPokemon() then --duel between players
		localDamageMultiplier = localDamageMultiplier / 7.0
	end

	if not attacker:isPokemon() and creature:isPokemon() then --wild pokemon damage
		localDamageMultiplier = localDamageMultiplier / 3.0
	end

	localDamageMultiplier = localDamageMultiplier * (0.3 + math.random(1, 20) * 0.01)

	if primaryDamage then primaryDamage = math.floor(primaryDamage * localDamageMultiplier) end
	if secondaryDamage then secondaryDamage = math.floor(secondaryDamage * localDamageMultiplier) end

	return primaryDamage, primaryType, secondaryDamage, secondaryType
end
