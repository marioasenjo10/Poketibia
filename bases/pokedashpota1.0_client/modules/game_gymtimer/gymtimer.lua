-- Cuenta atras del combate contra un lider de gimnasio (6 minutos), arriba en el centro del mapa.
-- El servidor la manda por el opcode 79 (data/npc/lib/npc.lua):
--   "segundos|Lider" al empezar el combate, "0" al terminar (gana, pierde o se acaba el tiempo).
-- El cliente solo cuenta hacia atras: quien corta el combate al llegar a 0 es el servidor.

local OPCODE_GYM_TIMER = 79

local timer = nil
local tickEvent = nil
local endsAt = 0

local function stopTimer()
  if tickEvent then
    removeEvent(tickEvent)
    tickEvent = nil
  end
  if timer then timer:hide() end
end

local function tick()
  tickEvent = nil
  if not timer then return end
  local left = math.max(0, math.ceil((endsAt - g_clock.millis()) / 1000))
  local label = timer:getChildById('time')
  label:setText(string.format('%d:%02d', math.floor(left / 60), left % 60))
  label:setColor(left <= 60 and '#ff5252' or '#ffffff')
  if left > 0 then
    tickEvent = scheduleEvent(tick, 250)
  end
end

local function createTimer()
  local mapPanel = modules.game_interface and modules.game_interface.getMapPanel and modules.game_interface.getMapPanel()
  if not mapPanel then return end
  timer = g_ui.createWidget('GymTimer', mapPanel)
  timer:addAnchor(AnchorTop, 'parent', AnchorTop)
  timer:addAnchor(AnchorHorizontalCenter, 'parent', AnchorHorizontalCenter)
  timer:setMarginTop(8)
  -- el clic se queda en el recuadro: sin esto pasaba al mapa y el jugador andaba hasta ahi
  timer.onMousePress = function() return true end
  timer.onMouseRelease = function() return true end
  timer:hide()
end

local function onGymTimerOpcode(protocol, opcode, buffer)
  local seconds, leader = (buffer or ''):match('^(%d+)|?(.*)$')
  seconds = tonumber(seconds) or 0
  if seconds <= 0 then
    stopTimer()
    return
  end
  if not timer then createTimer() end
  if not timer then return end
  endsAt = g_clock.millis() + seconds * 1000
  timer:getChildById('leader'):setText(leader ~= '' and ('Combate contra ' .. leader) or 'Combate de gimnasio')
  timer:show()
  timer:raise()
  if tickEvent then removeEvent(tickEvent) end
  tick()
end

function init()
  g_ui.importStyle('gymtimer')
  ProtocolGame.registerExtendedOpcode(OPCODE_GYM_TIMER, onGymTimerOpcode)
  connect(g_game, { onGameEnd = stopTimer })
end

function terminate()
  ProtocolGame.unregisterExtendedOpcode(OPCODE_GYM_TIMER)
  disconnect(g_game, { onGameEnd = stopTimer })
  stopTimer()
  if timer then
    timer:destroy()
    timer = nil
  end
end
