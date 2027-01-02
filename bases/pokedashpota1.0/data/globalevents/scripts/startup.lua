-- Centro Pokemon de Pueblo Paleta: rellena de alfombra el hueco del medio (el mapa no se toca)
local CARPET_ID = 4398
local carpetHoles = {
	{x1 = 683, y1 = 1196, x2 = 688, y2 = 1201, z = 7}
}

local function fillCarpetHoles()
	for _, hole in ipairs(carpetHoles) do
		for x = hole.x1, hole.x2 do
			for y = hole.y1, hole.y2 do
				local pos = Position(x, y, hole.z)
				local tile = Tile(pos)
				if tile and tile:getGround() and tile:getItemCountById(CARPET_ID) == 0 then
					-- lo que ya hay (las maquinas de las esquinas) se aparta y vuelve encima de la alfombra
					local above = {}
					for _, item in ipairs(tile:getItems() or {}) do
						above[#above + 1] = item
					end
					local aside = Position(x == hole.x1 and x + 1 or x - 1, y, hole.z)
					for i = 1, #above do
						above[i]:moveTo(aside)
					end
					Game.createItem(CARPET_ID, 1, pos)
					for i = #above, 1, -1 do
						above[i]:moveTo(pos)
					end
				end
			end
		end
	end
end

-- Tejados de las ciudades: claraboyas, aires, jardineras, chimeneas... (la lista esta en data/lib/core/tejados_datos.lua)
-- Solo se ponen al arrancar, el mapa no se toca. Para quitarlos basta con vaciar esa lista.
local function decorateRoofs()
	for _, decor in ipairs(ROOF_DECOR or {}) do
		local pos = Position(decor[1], decor[2], decor[3])
		local tile = Tile(pos)
		if tile and tile:getGround() and not tile:getHouse() and tile:getItemCountById(decor[4]) == 0 then
			Game.createItem(decor[4], 1, pos)
		end
	end
end

-- Hierba, piedrecitas y sombra al pie de los muros de piedra y las mesetas (lista en data/lib/core/apoyos_datos.lua)
-- Solo se ponen al arrancar, el mapa no se toca. Para quitarlos basta con vaciar esa lista.
local function decorateWallFeet()
	for _, group in ipairs(WALL_FOOT or {}) do
		local itemId, z, runs = group[1], group[2], group[3]
		for i = 1, #runs, 3 do
			for x = runs[i + 1], runs[i + 1] + runs[i + 2] - 1 do
				local pos = Position(x, runs[i], z)
				local tile = Tile(pos)
				-- en una escalera no: lo que se pone ahi cae a otro piso
				if tile and tile:getGround() and not tile:getHouse() and not tile:hasFlag(TILESTATE_FLOORCHANGE) then
					Game.createItem(itemId, 1, pos)
				end
			end
		end
	end
end

-- Gimnasios de Surge, Erika, Koga, Sabrina, Blaine y Giovanni (lista en data/lib/core/salas_datos.lua)
-- Cambia el suelo, quita los adornos viejos y pone los nuevos. Solo al arrancar: el mapa no se toca.
local function decorateGymRooms()
	-- obra previa: la sala de Erika crece una fila hacia arriba
	for _, entry in ipairs(GYM_CLEAR or {}) do
		local tile = Tile(Position(entry[2], entry[3], entry[4]))
		local item = tile and tile:getItemById(entry[1])
		if item then
			item:remove()
		end
	end
	for _, entry in ipairs(GYM_BUILD or {}) do
		local pos = Position(entry[2], entry[3], entry[4])
		if not Tile(pos) then
			Game.createTile(pos)
		end
		Game.createItem(entry[1], 1, pos)
	end
	for _, room in ipairs(GYM_ROOMS or {}) do
		local grounds, remove = {}, {}
		for _, id in ipairs(room.grounds) do grounds[id] = true end
		for _, id in ipairs(room.remove) do remove[id] = true end
		for x = room.x - room.margin, room.x + room.w - 1 do
			for y = room.y - room.margin, room.y + room.h - 1 do
				local tile = Tile(Position(x, y, room.z))
				if tile then
					local ground = tile:getGround()
					local inside = ground and grounds[ground:getId()]
					if inside or not ground then
						for _, item in ipairs(tile:getItems() or {}) do
							if remove[item:getId()] then
								item:remove()
							end
						end
					end
					if inside then
						ground:transform(room.floor)
					end
				end
			end
		end
		for _, pos in ipairs(room.fill) do
			Game.createItem(room.floor, 1, Position(pos[1], pos[2], room.z))
		end
		for _, item in ipairs(room.items) do
			Game.createItem(item[1], 1, Position(item[2], item[3], room.z))
		end
	end
end

-- Cripta del final de la Torre de Ciudad Lavanda (datos en data/lib/core/cripta_datos.lua)
-- Quita lo viejo, pone el suelo donde se anda y el dibujo de fuera donde no. Solo al arrancar: el mapa no se toca.
local function decorateCrypt()
	local crypt = CRYPT
	if not crypt then
		return
	end
	local grounds, keep = {}, {}
	for _, id in ipairs(crypt.grounds) do grounds[id] = true end
	for _, id in ipairs(crypt.keep) do keep[id] = true end
	local function isWalkable(x, y)
		for _, area in ipairs(crypt.walk) do
			if x >= area[1] and x <= area[3] and y >= area[2] and y <= area[4] then
				return true
			end
		end
		return false
	end
	-- cada lienzo va en dos partes: la que toca segun la fila
	local function pick(parts, y)
		for _, part in ipairs(parts) do
			if y <= part[2] then
				return part[1]
			end
		end
	end
	for x = crypt.x1 - 8, crypt.x2 + 8 do
		for y = crypt.y1 - 8, crypt.y2 + 8 do
			local pos = Position(x, y, crypt.z)
			local tile = Tile(pos)
			local ground = tile and tile:getGround()
			if ground then
				local inside = x >= crypt.x1 and x <= crypt.x2 and y >= crypt.y1 and y <= crypt.y2 and grounds[ground:getId()]
				for _, item in ipairs(tile:getItems() or {}) do
					local id = item:getId()
					if id == crypt.sparkle or (inside and not keep[id]) then
						item:remove()
					end
				end
				if inside then
					if isWalkable(x, y) then
						ground:transform(pick(crypt.floors, y))
					else
						ground:transform(crypt.rock)
						Game.createItem(pick(crypt.veils, y), 1, pos)
					end
				end
			end
		end
	end
	for _, item in ipairs(crypt.items) do
		Game.createItem(item[1], 1, Position(item[2], item[3], crypt.z))
	end
	for _, pos in ipairs(crypt.edge) do
		Game.createItem(crypt.solid, 1, Position(pos[1], pos[2], crypt.z))
	end
	for _, door in ipairs(crypt.doors) do
		local tile = Tile(Position(door[3], door[4], crypt.z))
		local item = tile and tile:getItemById(door[1])
		if item then
			item:transform(door[2])
			item:setAttribute(ITEM_ATTRIBUTE_ACTIONID, 1000 + crypt.doorLevel)
		end
	end
	for _, entry in ipairs(crypt.walls) do
		local tile = Tile(Position(entry[2], entry[3], entry[4]))
		local item = tile and tile:getItemById(entry[1])
		if item then
			item:remove()
		end
	end
end

-- Linea de tren de Kanto y arreglos junto a los Centros Pokemon (lista en data/lib/core/tren_datos.lua, de tools/visual).
-- Las vias quedan al aire, las estaciones conservan su techo. Solo se hace al arrancar, el mapa no se toca.
local function decorateTrain()
	local line = TRAIN_LINE
	if not line then
		return
	end
	local function each(runs, z, visit)
		for y, x, count in runs:gmatch("(%d+) (%d+) (%d+)") do
			for i = 0, count - 1 do
				local tile = Tile(Position(x + i, tonumber(y), z))
				if tile then
					visit(tile)
				end
			end
		end
	end

	each(line.open[2], line.open[1], function(tile)
		for _, item in ipairs(tile:getItems() or {}) do
			item:remove()
		end
		local ground = tile:getGround()
		if ground then
			ground:remove()
		end
	end)
	each(line.deck[3], line.deck[2], function(tile)
		local ground = tile:getGround()
		if ground then
			ground:transform(line.deck[1])
		end
	end)
	for _, entry in ipairs(line.remove) do
		local tile = Tile(Position(entry[2], entry[3], entry[4]))
		local ground = tile and tile:getGround()
		local item = ground and ground:getId() == entry[1] and ground or tile and tile:getItemById(entry[1])
		if item then
			item:remove()
		end
	end
	for _, entry in ipairs(line.grounds) do
		local pos = Position(entry[2], entry[3], entry[4])
		local tile = Tile(pos)
		local ground = tile and tile:getGround()
		if ground then
			ground:transform(entry[1])
		else
			Game.createItem(entry[1], 1, pos)
		end
	end
	for _, entry in ipairs(line.swap) do
		local tile = Tile(Position(entry[3], entry[4], entry[5]))
		local item = tile and tile:getItemById(entry[1])
		if item then
			item:transform(entry[2])
		end
	end
	for _, entry in ipairs(line.add) do
		Game.createItem(entry[1], 1, Position(entry[2], entry[3], entry[4]))
	end
	TRAIN_LINE = nil
end

-- Tejados con volumen y sombras de los edificios (listas en data/lib/core/sombras_datos.lua; las escribe tools/visual).
-- Solo se ponen al arrancar, el mapa no se toca.
local function decorateShadows()
	local function isIndoors(pos)
		for _, area in ipairs(MAP_FIXES and MAP_FIXES.noShadow or {}) do
			if pos.z == area[5] and pos.x >= area[1] and pos.x <= area[3] and pos.y >= area[2] and pos.y <= area[4] then
				return true
			end
		end
		return false
	end
	local function place(groups, visit)
		for _, group in ipairs(groups or {}) do
			for y, x, count in group[3]:gmatch("(%d+) (%d+) (%d+)") do
				for i = 0, count - 1 do
					local pos = Position(x + i, tonumber(y), group[2])
					local tile = Tile(pos)
					if tile then
						visit(tile, pos, group[1])
					end
				end
			end
		end
	end

	place(ROOF_TILES, function(_, pos, id)
		Game.createItem(id, 1, pos)
	end)
	-- los objetos de sombra tienen orden 2 en items.otb: quedan solos encima de los bordes y debajo de muros y muebles
	place(SHADOW_TILES, function(_, pos, id)
		if not isIndoors(pos) then
			Game.createItem(id, 1, pos)
		end
	end)
	SHADOW_IDS = {} -- lo que no hay que quitar al rehacer un suelo despues (lib/core/caminos_datos.lua)
	for _, group in ipairs(SHADOW_TILES or {}) do
		SHADOW_IDS[group[1]] = true
	end
	ROOF_TILES, SHADOW_TILES = nil, nil
end

-- Fachadas nuevas (lista en data/lib/core/fachadas_datos.lua). Solo al arrancar: el mapa no se toca.
local function decorateFacades()
	local function find(id, x, y, z)
		local tile = Tile(Position(x, y, z))
		return tile and tile:getItemById(id)
	end
	for _, facade in ipairs(FACADES or {}) do
		for _, entry in ipairs(facade.remove) do
			local item = find(entry[1], entry[2], entry[3], entry[4])
			if item then
				item:remove()
			end
		end
		for _, entry in ipairs(facade.swap) do
			local item = find(entry[1], entry[3], entry[4], entry[5])
			if item then
				item:transform(entry[2])
			end
		end
		for _, entry in ipairs(facade.add) do
			local pos = Position(entry[2], entry[3], entry[4])
			if Tile(pos) then
				Game.createItem(entry[1], 1, pos)
			end
		end
	end
	FACADES = nil
end

-- Retoques sueltos del mapa (lista en data/lib/core/retoques_datos.lua). Solo al arrancar: el mapa no se toca.
local MAP_FIX_BLOCK = 31425 -- objeto sin dibujo que no deja pasar
local MAP_FIX_RAMPS = {1398, 1400, 1402, 1404, 6754, 9746}

local function applyMapFixes()
	local fixes = MAP_FIXES
	if not fixes then
		return
	end
	local function find(id, x, y, z)
		local tile = Tile(Position(x, y, z))
		if not tile then
			return nil
		end
		local ground = tile:getGround()
		return ground and ground:getId() == id and ground or tile:getItemById(id)
	end
	for _, entry in ipairs(fixes.remove) do
		local item = find(entry[1], entry[2], entry[3], entry[4])
		if item then
			item:remove()
		else
			print("[Warning - applyMapFixes] No esta el objeto " .. table.concat(entry, ", "))
		end
	end
	for _, entry in ipairs(fixes.add) do
		local pos = Position(entry[2], entry[3], entry[4])
		if not Tile(pos) then
			Game.createTile(pos)
		end
		Game.createItem(entry[1], 1, pos)
	end
	for _, group in ipairs(fixes.swap) do
		for x, y in group[4]:gmatch("(%d+) (%d+)") do
			local item = find(group[1], tonumber(x), tonumber(y), group[3])
			if item then
				item:transform(group[2])
			end
		end
	end
	for _, group in ipairs(fixes.block) do
		for x, y in group[2]:gmatch("(%d+) (%d+)") do
			x, y = tonumber(x), tonumber(y)
			local hole = find(459, x, y, group[1])
			if hole then
				hole:remove() -- sin suelo no se puede pisar y se sigue viendo el piso de abajo
			else
				-- una rampa o un agujero manda al otro piso lo que se pone encima: se quita, se tapa y se vuelve a poner
				for _, id in ipairs(MAP_FIX_RAMPS) do
					local pos, count = Position(x, y, group[1]), 0
					local ramp = find(id, x, y, group[1])
					while ramp and count < 5 do -- algunas estan puestas dos veces
						ramp:remove()
						count = count + 1
						ramp = find(id, x, y, group[1])
					end
					if count > 0 then
						Game.createItem(MAP_FIX_BLOCK, 1, pos)
						for _ = 1, count do
							Game.createItem(id, 1, pos)
						end
					end
				end
			end
		end
	end
	for _, entry in ipairs(fixes.teleports) do
		local item = find(1387, entry[1], entry[2], entry[3])
		local teleport = item and Teleport(item.uid)
		if teleport then
			teleport:setDestination(Position(entry[4], entry[5], entry[6]))
		else
			print("[Warning - applyMapFixes] No hay teletransporte en " .. table.concat(entry, ", "))
		end
	end
	for _, door in ipairs(fixes.doors) do
		local item = find(door[1], door[3], door[4], door[5])
		if item then
			item:setAttribute(ITEM_ATTRIBUTE_ACTIONID, 1000 + door[2])
		end
	end
end

function onStartup()
	math.randomseed(os.mtime())
	fillCarpetHoles()
	applyMapFixes()
	decorateGymRooms()
	decorateCrypt()
	decorateTrain()
	local shadowsAt = os.mtime()
	decorateShadows()
	print(">> Shadows and roofs placed in " .. (os.mtime() - shadowsAt) .. " ms")
	decorateRoofs() -- despues de los tejados, para que las chimeneas queden encima
	decorateWallFeet()
	decorateFacades()
	placeTrainStaff() -- revisores de las estaciones (lib/core/trenes.lua)
	guaridaBuild() -- entradas de las guaridas (lib/core/guaridas.lua)
	retoBuild() -- retos de grupo (lib/core/retos.lua)
	hondasBuild() -- las cuevas de debajo de la Liga (lib/core/hondas.lua)
	decorateTowns() -- adornos de las ciudades vacias (lib/core/ciudades_datos.lua)
	pathsBuild() -- caminos unidos (lib/core/caminos_datos.lua); despues de decorateTowns
	bordersBuild() -- rocas y bordes que faltaban en el mapa (lib/core/bordes_datos.lua)
	villageBuild() -- laboratorio y casas de Pueblo Primavera (lib/core/pueblo_primavera.lua); despues de decorateTowns
	neighboursBuild() -- vecinos con un encargo en las ciudades fuera de la historia
	atlanBuild() -- la ciudad sumergida (lib/core/atlan.lua)
	vetaBuild() -- el pueblo minero de debajo del mar (lib/core/veta.lua)
	johtoLeagueBuild() -- Liga de Johto (lib/core/liga_johto.lua)
	startDayLight() -- color del dia y de la noche (lib/core/luzdia.lua)

	db.query("TRUNCATE TABLE `players_online`")
	db.asyncQuery("DELETE FROM `guild_wars` WHERE `status` = 0")
	db.asyncQuery("DELETE FROM `players` WHERE `deletion` != 0 AND `deletion` < " .. os.time())
	db.asyncQuery("DELETE FROM `ip_bans` WHERE `expires_at` != 0 AND `expires_at` <= " .. os.time())
	db.asyncQuery("DELETE FROM `market_history` WHERE `inserted` <= " .. (os.time() - configManager.getNumber(configKeys.MARKET_OFFER_DURATION)))

	-- Move expired bans to ban history
	local resultId = db.storeQuery("SELECT * FROM `account_bans` WHERE `expires_at` != 0 AND `expires_at` <= " .. os.time())
	if resultId ~= false then
		repeat
			local accountId = result.getDataInt(resultId, "account_id")
			db.asyncQuery("INSERT INTO `account_ban_history` (`account_id`, `reason`, `banned_at`, `expired_at`, `banned_by`) VALUES (" .. accountId .. ", " .. db.escapeString(result.getDataString(resultId, "reason")) .. ", " .. result.getDataLong(resultId, "banned_at") .. ", " .. result.getDataLong(resultId, "expires_at") .. ", " .. result.getDataInt(resultId, "banned_by") .. ")")
			db.asyncQuery("DELETE FROM `account_bans` WHERE `account_id` = " .. accountId)
		until not result.next(resultId)
		result.free(resultId)
	end

	-- Check house auctions
	local resultId = db.storeQuery("SELECT `id`, `highest_bidder`, `last_bid`, (SELECT `balance` FROM `players` WHERE `players`.`id` = `highest_bidder`) AS `balance` FROM `houses` WHERE `owner` = 0 AND `bid_end` != 0 AND `bid_end` < " .. os.time())
	if resultId ~= false then
		repeat
			local house = House(result.getDataInt(resultId, "id"))
			if house ~= nil then
				local highestBidder = result.getDataInt(resultId, "highest_bidder")
				local balance = result.getDataLong(resultId, "balance")
				local lastBid = result.getDataInt(resultId, "last_bid")
				if balance >= lastBid then
					db.query("UPDATE `players` SET `balance` = " .. (balance - lastBid) .. " WHERE `id` = " .. highestBidder)
					house:setOwnerGuid(highestBidder)
				end
				db.asyncQuery("UPDATE `houses` SET `last_bid` = 0, `bid_end` = 0, `highest_bidder` = 0, `bid` = 0 WHERE `id` = " .. house:getId())
			end
		until not result.next(resultId)
		result.free(resultId)
	end
end
