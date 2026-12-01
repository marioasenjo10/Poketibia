-- Reloj del combate de gimnasio. El tiempo lo manda el servidor (data/lib/core/gymfight.lua):
-- opcode 93 con "start|<segundos>" al empezar y "stop" al terminar. Aqui solo se pinta.
local OPCODE_GYM_FIGHT = 93
local RED_SECONDS = 60   -- el ultimo minuto va en rojo

local clock = nil
local tickEvent = nil
local endsAt = 0

local function hide()
  if tickEvent then removeEvent(tickEvent) tickEvent = nil end
  if clock then clock:hide() end
end

local function tick()
  tickEvent = nil
  if not clock then return end
  local left = math.max(0, math.ceil(endsAt - g_clock.seconds()))
  local label = clock:getChildById('time')
  label:setText(string.format('%d:%02d', math.floor(left / 60), left % 60))
  label:setColor(left <= RED_SECONDS and '#ff4a4a' or '#ffffff')
  clock:setBorderColor(left <= RED_SECONDS and '#ff4a4a' or '#c9a227')
  -- a cero se queda en pantalla hasta que el servidor mande parar
  if left > 0 then tickEvent = scheduleEvent(tick, 250) end
end

local function onGymFight(protocol, opcode, buffer)
  -- las escenas van aparte (gymscene.lua) y no tocan el reloj
  if onGymScene(buffer) then return end
  local seconds = tonumber(buffer:match('^start|(%d+)$'))
  hide()
  if not seconds then return end
  endsAt = g_clock.seconds() + seconds
  clock:getChildById('caption'):setText(tr('Gym battle'))
  clock:show()
  clock:raise()
  tick()
end

function init()
  clock = g_ui.displayUI('gymfight')
  clock:hide()
  initScene()
  ProtocolGame.registerExtendedOpcode(OPCODE_GYM_FIGHT, onGymFight)
  connect(g_game, { onGameStart = hide, onGameEnd = hide })
end

function terminate()
  ProtocolGame.unregisterExtendedOpcode(OPCODE_GYM_FIGHT)
  disconnect(g_game, { onGameStart = hide, onGameEnd = hide })
  hide()
  terminateScene()
  if clock then clock:destroy() clock = nil end
end
