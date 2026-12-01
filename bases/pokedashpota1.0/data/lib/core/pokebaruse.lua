-- Pociones, revivir y Pokedex sobre la Pokebar (cliente: game_pokemonbar). En la Pokebar no hay Poke Balls de verdad, asi
-- que el cliente manda "pkdbar <fila> <idClienteDelObjeto>" y aqui se usa el objeto sobre esa ball con LOS MISMOS
-- scripts que al usarlo sobre el cinturon (mismas reglas, Liga, combates y gasto). Si ese Pokemon esta fuera, la
-- pocion va al Pokemon.

local scripts = {
	potion = {path = "data/actions/scripts/poke/potion.lua", ids = {27642, 27643, 27641, 27647, 27646}},
	revive = {path = "data/actions/scripts/poke/revive.lua", ids = {2267, 27645}},
	pokedex = {path = "data/actions/scripts/poke/pokedex.lua", ids = {2263}}, -- abre la ficha; no se gasta
}
local WAIT_SECONDS = 1 -- la misma espera que pone el juego entre dos usos
local lastUse = {}
local loaded = {}

local function onUseOf(kind)
	if not loaded[kind] then
		local env = setmetatable({}, {__index = _G})
		local chunk = assert(loadfile(scripts[kind].path, "t", env))
		chunk()
		loaded[kind] = env.onUse
	end
	return loaded[kind]
end

local function findByClientId(clientId)
	for kind, info in pairs(scripts) do
		for _, id in ipairs(info.ids) do
			local itemType = ItemType(id)
			if itemType:getId() ~= 0 and itemType:getClientId() == clientId then
				return kind, id
			end
		end
	end
	return nil
end

function onPokebarUseRequest(player, param)
	local row, clientId = tostring(param):match("^(%d+)%s+(%d+)$")
	row, clientId = tonumber(row), tonumber(clientId)
	if not row then
		return
	end
	local kind, itemId = findByClientId(clientId)
	if not kind then
		player:sendCancelMessage(T(player, "pokebar.only_heal"))
		return
	end
	local ball = player:getPokeballs()[row]
	if not ball then
		player:refreshPokemonBar({}, {})
		return
	end
	local item = player:getItemById(itemId, true)
	if not item then
		player:sendCancelMessage(T(player, "pokebar.no_item"))
		return
	end
	local now = os.time()
	if lastUse[player:getId()] and now - lastUse[player:getId()] < WAIT_SECONDS then
		return
	end
	lastUse[player:getId()] = now

	local target = ball
	if kind == "potion" and ball:getSpecialAttribute("isBeingUsed") == 1 then
		local summon = player:getSummons()[1]
		if summon and player:getUsingBall() == ball then
			target = summon
		end
	end
	local position = player:getPosition()
	onUseOf(kind)(player, item, position, target, position, true)
end
