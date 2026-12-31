-- Combate de gimnasio con puesto y reloj (lo usa Brock; pensado para los demas lideres).
-- Al aceptar el reto, el combate no empieza hasta que el retador pisa su puesto; cuenta 3, 2, 1 y arranca el reloj.
-- Si se acaba el tiempo o sale del gimnasio, pierde. El reloj lo pinta el cliente (modules/game_gymfight).
--
-- Uso desde el script del lider (onThink va una vez por segundo):
--   local fight = GymFight.new({spot = Position(x, y, z), area = {x0 =, y0 =, x1 =, y1 =, z =}})
--   fight:request(player)        al aceptar el reto
--   fight:victory(player, medal) al ganar: pide al cliente la escena de victoria (antes de soltar al jugador)
--   fight:think(player)          en cada onThink; devuelve "wait", "start", "fight", "nospot", "timeout" o "left"
--   fight:stop(cid)              al soltar al jugador (gane, pierda o se vaya)

OPCODE_GYM_FIGHT = 93
GYM_FIGHT_SECONDS = 360     -- duracion del combate
GYM_SPOT_SECONDS = 60       -- tiempo para ponerse en el puesto
GYM_COUNTDOWN = 3
GYM_INTRO_SECONDS = 6       -- escena "VS" al pisar el puesto, antes de la cuenta atras

GymFight = {}
GymFight.__index = GymFight

function GymFight.new(config)
	return setmetatable({spot = config.spot, area = config.area, leader = config.leader, team = config.team, states = {}}, GymFight)
end

function GymFight:onSpot(player)
	local position = player:getPosition()
	return position.x == self.spot.x and position.y == self.spot.y and position.z == self.spot.z
end

function GymFight:inside(player)
	local position, area = player:getPosition(), self.area
	return position.z == area.z and position.x >= area.x0 and position.x <= area.x1
		and position.y >= area.y0 and position.y <= area.y1
end

local function announce(player, text)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, text)
end

local function isMounted(player)
	return player:isOnFly() or player:isOnRide() or player:isOnSurf()
end

-- nombres de los pokemon del retador que pueden luchar, para la escena
local function playerTeam(player)
	local names = {}
	for _, ball in ipairs(player:getPokeballs()) do
		local name = ball:getSpecialAttribute("pokeName")
		if name and ballCanFight(player, ball) and #names < 6 then
			names[#names + 1] = name
		end
	end
	return table.concat(names, ",")
end

-- queda vivo y el entrenador tiene nivel para sacarlo. Los que piden mas nivel no cuentan: si solo quedan
-- esos, el combate acaba (antes habia que esperar a que se agotara el reloj). Lo usan los lideres y la Liga
function ballCanFight(player, ball)
	if (tonumber(ball:getSpecialAttribute("pokeHealth")) or 0) <= 0 then
		return false
	end
	local name = ball:getSpecialAttribute("pokeName")
	return not name or player:getLevel() >= (getPokemonRequiredLevel(name) or 0)
end

-- Alto Mando: la misma escena "VS" al aceptar el reto. Devuelve cuando acaba; hasta entonces el lider no saca nada
function leagueIntro(player, leader, pokemons)
	local team = {}
	for _, pokemon in ipairs(pokemons) do
		team[#team + 1] = pokemon.name
	end
	player:sendExtendedOpcode(OPCODE_GYM_FIGHT, table.concat({"vs", leader, GYM_INTRO_SECONDS,
		table.concat(team, ","), playerTeam(player)}, "|"))
	return os.time() + GYM_INTRO_SECONDS
end

function GymFight:victory(player, medal)
	player:sendExtendedOpcode(OPCODE_GYM_FIGHT, "win|" .. self.leader .. "|" .. (medal and 1 or 0))
end

function GymFight:request(player)
	self.states[player:getId()] = {phase = "wait", limit = os.time() + GYM_SPOT_SECONDS}
	announce(player, T(player, "gym.go_spot"))
	self.spot:sendMagicEffect(CONST_ME_MAGIC_GREEN, player)
end

function GymFight:think(player)
	local state = self.states[player:getId()]
	if not state then
		return "none"
	end

	if state.phase == "fight" then
		if not self:inside(player) then
			return "left"
		end
		if os.time() >= state.limit then
			return "timeout"
		end
		return "fight"
	end

	if not self:onSpot(player) then
		-- si se aparta durante la cuenta atras, vuelve a esperar
		state.count = nil
		self.spot:sendMagicEffect(CONST_ME_MAGIC_GREEN, player)
		if os.time() > state.limit then
			return "nospot"
		end
		return "wait"
	end

	-- hay que bajarse del Pokemon: montado no se puede sacar a otro. Sigue corriendo el tiempo del puesto
	if isMounted(player) then
		state.count = nil
		if os.time() > state.limit then
			return "nospot"
		end
		if os.time() >= (state.nextWarning or 0) then
			state.nextWarning = os.time() + 5
			announce(player, T(player, "gym.dismount"))
		end
		return "wait"
	end

	-- primero la escena de presentacion (una vez por reto); la cuenta atras espera a que acabe
	if self.leader and not state.introEnds then
		state.introEnds = os.time() + GYM_INTRO_SECONDS
		player:sendExtendedOpcode(OPCODE_GYM_FIGHT, table.concat({"vs", self.leader, GYM_INTRO_SECONDS,
			table.concat(self.team or {}, ","), playerTeam(player)}, "|"))
	end
	if state.introEnds and os.time() < state.introEnds then
		return "wait"
	end

	state.count = state.count or GYM_COUNTDOWN
	if state.count > 0 then
		announce(player, tostring(state.count) .. "...")
		self.spot:sendMagicEffect(CONST_ME_MAGIC_BLUE, player)
		state.count = state.count - 1
		return "wait"
	end

	state.phase = "fight"
	state.limit = os.time() + GYM_FIGHT_SECONDS
	announce(player, T(player, "gym.fight_start", math.floor(GYM_FIGHT_SECONDS / 60)))
	player:sendExtendedOpcode(OPCODE_GYM_FIGHT, "start|" .. GYM_FIGHT_SECONDS)
	return "start"
end

function GymFight:stop(cid)
	local state = self.states[cid]
	self.states[cid] = nil
	local player = Player(cid)
	if player and state and state.phase == "fight" then
		player:sendExtendedOpcode(OPCODE_GYM_FIGHT, "stop")
	end
end
