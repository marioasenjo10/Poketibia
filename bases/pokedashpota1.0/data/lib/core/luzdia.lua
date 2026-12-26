-- Color de la luz segun la hora del juego (un dia dura una hora real). El motor ya oscurece la noche, pero en
-- gris: aqui se manda a cada cliente el color, el atardecer y el amanecer, y una noche azulada en la que se ve.
-- La hora va en minutos de juego (0-1439); cada 10 segundos reales pasan 4.
OPCODE_DAYLIGHT = 96 -- "dia", "tarde" o "noche" para modules/game_ambience

-- desde esa hora: {hora, fuerza 0-255, color 0-215, momento}
local HOURS = {
	{0, 140, 137, "noche"}, {395, 148, 137, "noche"}, {407, 155, 173, "noche"}, {419, 175, 173, "tarde"},
	{431, 195, 208, "tarde"}, {445, 215, 208, "dia"}, {460, 235, 215, "dia"}, {470, 250, 215, "dia"},
	{1236, 240, 208, "dia"}, {1248, 230, 207, "tarde"}, {1262, 215, 207, "tarde"}, {1276, 200, 207, "tarde"},
	{1290, 185, 207, "tarde"}, {1304, 175, 166, "tarde"}, {1318, 160, 166, "noche"}, {1332, 150, 137, "noche"},
	{1346, 140, 137, "noche"},
}

-- hora puesta con /hora (talkactions/scripts/hora.lua); nil: la del juego
dayLightForced = nil

function dayLightNow()
	local now, found = (dayLightForced or getWorldTime()) % 1440, HOURS[1]
	for _, hour in ipairs(HOURS) do
		if now >= hour[1] then
			found = hour
		end
	end
	return found
end

function Player.sendDayLight(self, light)
	light = light or dayLightNow()
	local message = NetworkMessage()
	message:addByte(0x82) -- luz del mundo
	message:addByte(light[2])
	message:addByte(light[3])
	message:sendToPlayer(self)
	message:delete()
	self:sendExtendedOpcode(OPCODE_DAYLIGHT, light[4])
end

-- El motor manda su propia luz justo cuando cambia la hora (al anochecer y al amanecer): hay que mandar la
-- nuestra enseguida detras. La hora cambia cada 10 segundos: se busca una vez ese momento y despues solo se mira
-- muchas veces alrededor de el. Todo cuelga de startDayLight (una vez al arrancar): el servidor carga las librerias
-- mas de una vez y eso no puede parar el reloj.
local EVERY = 10000

function startDayLight()
	dayLightRun = (dayLightRun or 0) + 1
	local run, lastTime, lastLight, turn = dayLightRun, getWorldTime(), nil, 0
	local look

	local function onHourChange(now, early)
		lastTime = now
		turn = turn + 1
		local light = dayLightNow()
		if light ~= lastLight or (now >= 415 and now <= 480) or (now >= 1290 and now <= 1360) then
			lastLight = light
			for _, player in ipairs(Game.getPlayers()) do
				player:sendDayLight(light)
			end
		end
		if early then
			-- la hora ya habia cambiado al empezar a mirar: hay que volver a encontrar el momento
			addEvent(look, 100, turn, 0)
			return
		end
		for delay = EVERY - 100, EVERY + 100, 20 do
			addEvent(look, delay, turn, delay == EVERY - 100 and 1 or 2)
		end
		addEvent(look, EVERY + 200, turn, 0)
	end

	-- step: 0 busca cada 100 ms hasta dar con el cambio; 1 primera mirada; 2 las siguientes
	look = function(fromTurn, step)
		if run ~= dayLightRun or fromTurn ~= turn then
			return
		end
		local now = getWorldTime()
		if now ~= lastTime then
			onHourChange(now, step == 1)
		elseif step == 0 then
			addEvent(look, 100, turn, 0)
		end
	end
	addEvent(look, 100, turn, 0)
end

function forceDayLight(minutes)
	dayLightForced = minutes
	local light = dayLightNow()
	for _, player in ipairs(Game.getPlayers()) do
		player:sendDayLight(light)
	end
end
