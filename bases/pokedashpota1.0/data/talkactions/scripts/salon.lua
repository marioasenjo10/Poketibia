-- /salon (solo GM): maquetas del edificio de torneos de cartas, para verlas dentro del juego.
--   /salon 1..5     monta esa maqueta y te lleva a la entrada
--   /salon volver   te devuelve a donde estabas
-- Se construyen en memoria en una zona vacia del mapa: no tocan global_dash.otbm y desaparecen
-- al reiniciar el servidor. Los datos estan en data/lib/salon_maquetas.lua.
local FILE = "data/lib/salon_maquetas.lua"

salonBuilt = salonBuilt or {}
salonBack = salonBack or {}

local function buildRows(rows, x0, y0, z)
	for r, row in ipairs(rows) do
		local x, last = x0, nil
		for cell in row:gmatch("%S+") do
			local times = 1
			if cell:sub(1, 1) == "~" then
				times = tonumber(cell:sub(2))
			else
				last = cell
			end
			for _ = 1, times do
				local pos = Position(x, y0 + r - 1, z)
				if last ~= "-" and not Tile(pos) then
					Game.createTile(pos)
					for id in last:gmatch("%d+") do
						Game.createItem(tonumber(id), 1, pos)
					end
				end
				x = x + 1
			end
		end
	end
end

function onSay(player, words, param)
	if not player:getGroup():getAccess() then
		return true
	end
	param = (param or ""):lower():match("^%s*(.-)%s*$")
	local id = player:getId()
	if param == "volver" then
		local back = salonBack[id]
		player:teleportTo(back and Position(back.x, back.y, back.z) or player:getTown():getTemplePosition())
		salonBack[id] = nil
		return false
	end

	local designs = dofile(FILE)
	local n = tonumber(param)
	local design = n and designs[n]
	if not design then
		local names = {}
		for i, d in ipairs(designs) do
			names[i] = i .. " " .. d.name
		end
		player:sendTextMessage(MESSAGE_INFO_DESCR, "/salon " .. table.concat(names, ", ") .. ". /salon volver")
		return false
	end
	if not salonBuilt[n] then
		buildRows(design.ground, design.x, design.y, 7)
		buildRows(design.roof, design.x + design.roofX, design.y + design.roofY, 6)
		salonBuilt[n] = true
	end
	if not salonBack[id] then
		local pos = player:getPosition()
		salonBack[id] = {x = pos.x, y = pos.y, z = pos.z}
	end
	player:teleportTo(Position(design.x + design.enter[1], design.y + design.enter[2], 7))
	player:sendTextMessage(MESSAGE_INFO_DESCR, n .. ". " .. design.name)
	return false
end
