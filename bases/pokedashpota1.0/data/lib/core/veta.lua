-- Veta Vieja: pueblo minero abandonado bajo el mar, al norte de Ciudad Fucsia (x 1124-1308, y 1169-1310, pisos 8
-- y 9). Estaba en el mapa, con Centro Pokemon, tienda y casas, pero no se podia entrar. En el .otbm se llama R'lyeh.
-- Textos: data/lang/veta.lua. Misiones: las "veta_" de lib/core/progression.lua.
local VETA_TOWN = 16

veta = {
	mine = Position(1199, 1268, 7), -- boca de la mina, al final del camino de tierra
	mineItem = 7525, -- entrada de madera con escalones: cae al piso de abajo
	ladder = 1386, -- justo debajo: sube a una casilla al sur de la boca
	miner = Position(1201, 1269, 7),
	barrels = {Position(1197, 1267, 7), Position(1202, 1268, 8)},
}

function vetaOnTown(player, townId)
	if townId == VETA_TOWN then
		progressionOnPlace(player, "veta")
	end
end

function vetaMinerText(player)
	local key = "start"
	if progressionIsTaskDone(player, "veta_ghosts") then
		key = "end"
	elseif progressionIsTaskDone(player, "veta_echo") then
		key = "ghosts"
	elseif progressionIsTaskDone(player, "veta_enter") then
		key = "echo"
	end
	return T(player, "veta.miner_" .. key)
end

-- el pueblo: tierra de la mina en vez del suelo morado, las vias hasta la plaza, faroles y barriles
local TOWN_Z = 8
local OLD_GROUND, GROUNDS = 31964, {7062, 7062, 7062, 7062, 7063, 7064, 7065, 7066}
local TOWN_BOX = {x1 = 1197, x2 = 1265, y1 = 1177, y2 = 1257}
local RAIL_ENDS = {{1201, 1242, 7131}, {1202, 1242, 7131}, {1203, 1242, 7135}, {1203, 1242, 7122},
	{1207, 1241, 7070}, {1207, 1241, 4460}, {1207, 1242, 7070}, {1207, 1243, 7070}, {1207, 1243, 4463}, {1207, 1244, 7071}, {1207, 1244, 4459}, {1207, 1245, 4459}, {1207, 1246, 4459}, {1207, 1247, 4459}, {1207, 1248, 4459}, {1207, 1249, 4459}, {1207, 1250, 4459}, {1207, 1251, 4459}} -- el final de via de la puerta y el borde del suelo viejo
local TOWN_ITEMS = { -- objeto -> "x y x y ..."
	{7121, "1208 1234 1208 1235 1208 1236 1208 1237 1208 1238 1208 1239 1208 1240 1208 1241 1242 1232 1242 1231"},
	{7122, "1203 1242 1204 1242 1205 1242 1206 1242 1207 1242 1209 1233 1210 1233 1211 1233 1212 1233 1213 1233 1214 1233 1215 1233 1216 1233 1217 1233 1218 1233 1219 1233 1220 1233 1221 1233 1222 1233 1223 1233 1224 1233 1225 1233 1226 1233 1227 1233 1228 1233 1229 1233 1230 1233 1231 1233 1232 1233 1233 1233 1234 1233 1235 1233 1236 1233 1237 1233 1238 1233 1239 1233 1240 1233 1241 1233 1243 1233 1244 1233 1245 1233 1246 1233 1247 1233 1248 1233 1249 1233 1250 1233 1251 1233 1252 1233 1253 1233 1254 1233"},
	{7123, "1208 1233"},
	{7126, "1208 1242"},
	{7129, "1242 1233"},
	{7131, "1252 1233 1253 1233"},
	{7134, "1242 1231"},
	{7135, "1254 1233"},
	{47329, "1231 1217 1253 1217 1231 1230 1253 1230 1210 1236 1229 1236 1246 1236 1231 1205 1231 1212 1215 1212 1224 1212 1215 1252 1224 1252 1240 1196 1253 1205 1210 1199 1236 1250"}, -- faroles
	{1770, "1207 1237 1209 1196 1210 1196 1230 1215 1255 1214 1237 1251 1229 1246 1254 1235 1211 1213 1247 1196"}, -- barriles
}

local function buildTown()
	for x = TOWN_BOX.x1, TOWN_BOX.x2 do
		for y = TOWN_BOX.y1, TOWN_BOX.y2 do
			local tile = Tile(Position(x, y, TOWN_Z))
			local ground = tile and tile:getGround()
			if ground and ground:getId() == OLD_GROUND then
				ground:transform(GROUNDS[(x * 7 + y * 13 + x * y) % #GROUNDS + 1])
			end
		end
	end
	for _, entry in ipairs(RAIL_ENDS) do
		local tile = Tile(Position(entry[1], entry[2], TOWN_Z))
		local item = tile and tile:getItemById(entry[3])
		if item then
			item:remove()
		end
	end
	for _, entry in ipairs(TOWN_ITEMS) do
		for x, y in entry[2]:gmatch("(%d+) (%d+)") do
			Game.createItem(entry[1], 1, Position(tonumber(x), tonumber(y), TOWN_Z))
		end
	end
end

function vetaBuild()
	buildTown()
	local below = Position(veta.mine.x, veta.mine.y, veta.mine.z + 1)
	local ladder = Game.createItem(veta.ladder, 1, below)
	local mine = Game.createItem(veta.mineItem, 1, veta.mine) -- lo ultimo: lo que se ponga despues cae abajo
	for _, position in ipairs(veta.barrels) do
		Game.createItem(1770, 1, position)
	end
	local npc = Game.createNpc("Nilo", veta.miner)
	if npc and npc.setMasterPos then
		npc:setMasterPos(veta.miner)
	end
	print(">> Veta Vieja: " .. (mine and ladder and "mina abierta" or "SIN entrada") .. (npc and "" or ", falta Nilo"))
end
