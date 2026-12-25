-- Experiencia. Como en cualquier servidor: cada Pokemon da una cantidad fija segun su tier y el servidor
-- la multiplica segun el nivel del jugador. Aqui esta todo lo que hay que tocar.
--
--   experiencia por derrota = valor del tier x multiplicador del nivel (x runa de experiencia y Explorer)
--
-- Ejemplo, un Gengar (T2, 5000): nivel 30 -> 10000; nivel 100 -> 6250; nivel 150 -> 5000; nivel 201 -> 2500.
-- Las cifras por nivel: python tools/expcheck.py

-- por derrota, antes de multiplicar. El tier es el de data/pokemon-tiers-review.csv
expByTier = {T7 = 250, T6 = 500, T5 = 900, T4 = 1500, T3 = 3000, T2 = 5000, T1 = 7500, Legendary = 12500}

-- multiplicador del servidor: {hasta este nivel, multiplicador}. El ultimo vale de ahi en adelante.
-- Para un evento de doble experiencia basta con cambiar expEventRate.
expRateStages = {
	{50, 2.0},
	{80, 1.5},
	{100, 1.25},
	{130, 1.15},
	{200, 1.0},
	{nil, 0.5},
}
expEventRate = 1.0

shinyExpFactor = 2 -- un shiny da el doble que su especie normal

-- cantidad propia (antes de multiplicar) para especies concretas; manda sobre el tier. Para las versiones
-- mas fuertes o para bajar a las flojas con tier alto, p. ej. expBySpecies = {["wild shark gengar"] = 7000}
expBySpecies = {}

-- capturas: valen tantas derrotas de ese Pokemon (con el mismo multiplicador). catch.lua pone ademas un
-- tope de 2 niveles por captura (5 si es shiny).
catchFirstKills = 10  -- primera captura de la especie
-- al principio valen menos: casi todo lo que se captura es nuevo y se llegaba al nivel 20 (tope de Brock)
-- antes de pisar Ciudad Plateada. {hasta este nivel, derrotas}; por encima, catchFirstKills
catchFirstStages = {
	{20, 4},
	{30, 7},
}
catchRepeatKills = 2  -- las siguientes

function getServerExpRate(level)
	for _, stage in ipairs(expRateStages) do
		if not stage[1] or level <= stage[1] then
			return stage[2] * expEventRate
		end
	end
	return expEventRate
end

-- especies sin tier (Ancient, Elder, disfraces, legendarios...): se decide por su experiencia base
local function expByBaseExperience(baseExp)
	if baseExp >= 1000 then
		return expByTier.Legendary
	elseif baseExp >= 80 then
		return expByTier.T1
	elseif baseExp > 50 then
		return expByTier.T2
	elseif baseExp > 45 then
		return expByTier.T3
	elseif baseExp > 40 then
		return expByTier.T4
	elseif baseExp > 32 then
		return expByTier.T5
	elseif baseExp > 28 then
		return expByTier.T6
	end
	return expByTier.T7
end

-- lo que vale la especie antes de multiplicar. baseExp: la experiencia de su archivo (para las sin tier)
function getSpeciesExp(name, baseExp)
	local lower = name:lower()
	if expBySpecies[lower] then
		return expBySpecies[lower]
	end
	local species, shiny = lower:gsub("^shiny ", "")
	local value = expBySpecies[species]
	if not value then
		-- el tier es el de la especie normal: algunos shiny tienen fila propia (Shiny Gengar es Legendary)
		local tier = getPokemonTierLabel and getPokemonTierLabel(species) or ""
		value = expByTier[tier]
		if not value then
			local normal = shiny > 0 and MonsterType(species)
			value = expByBaseExperience(normal and normal:getExperience() or baseExp)
		end
	end
	return shiny > 0 and value * shinyExpFactor or value
end

function getWildExp(level, name, baseExp)
	return getSpeciesExp(name, baseExp) * getServerExpRate(level)
end

function getCatchExp(level, name, baseExp, first)
	local kills = catchRepeatKills
	if first then
		kills = catchFirstKills
		for _, stage in ipairs(catchFirstStages) do
			if level <= stage[1] then
				kills = stage[2]
				break
			end
		end
	end
	return getWildExp(level, name, baseExp) * kills
end
