-- Cartel con el nombre de la region al llegar a ella (cliente: modules/game_region, opcode 119).
-- Se llama al viajar: con los Profesores (progression.lua), con el teletransporte de un Pokemon
-- (summon_teleport.lua) y al bajar a las Hondas (hondas.lua).
local OPCODE_REGION = 119

-- seen: storage que guarda si ya ha estado (para decir NUEVA REGION solo la primera vez)
local regions = {
	kanto = {info = "region.kanto"},
	johto = {info = "region.johto", seen = 5200041},
	hondas = {info = "hondas.title_info", seen = 5200040},
	atlan = {info = "atlan.title_info", seen = 5200042, new = "atlan.title_new"}, -- la ciudad sumergida (atlan.lua)
}

function regionShow(player, name)
	local region = regions[name]
	if not region then
		return
	end
	local first = region.seen and player:getStorageValue(region.seen) ~= 1
	if first then
		player:setStorageValue(region.seen, 1)
	end
	player:sendExtendedOpcode(OPCODE_REGION, table.concat({name, player:getLanguage(),
		first and T(player, region.new or "hondas.title_new") or "", T(player, region.info)}, "|"))
end

-- solo la primera vez que llega. true si lo ha ensenado
function regionShowFirst(player, name)
	if player:getStorageValue(regions[name].seen) ~= 1 then
		regionShow(player, name)
		return true
	end
	return false
end

-- region de una ciudad. Solo las que tienen cartel; las demas (Outland aparte) cuentan como Kanto si estan en
-- su mapa y como ninguna si no
function regionOf(position)
	if position.x >= JOHTO_AREA.fromX and position.x <= JOHTO_AREA.toX
			and position.y >= JOHTO_AREA.fromY and position.y <= JOHTO_AREA.toY then
		return "johto"
	end
	local outland = Town("Outland")
	if outland then
		local temple = outland:getTemplePosition()
		if math.abs(temple.x - position.x) <= 20 and math.abs(temple.y - position.y) <= 20 and temple.z == position.z then
			return "hondas"
		end
	end
	return "kanto"
end

-- tras un viaje: ensena el cartel si se ha cambiado de region
function regionArrive(player, from)
	local region = regionOf(player:getPosition())
	if region ~= regionOf(from) then
		regionShow(player, region)
	end
end
