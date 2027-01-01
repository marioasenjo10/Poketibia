-- Cartel con el nombre de una region al llegar a ella (data/lib/core/hondas.lua). El servidor manda por el opcode 119:
--   region|idioma|linea de arriba|linea de abajo
-- El nombre es una imagen por idioma: images/<region>_<es|pt|en>.png. El cartel no estorba: los clics lo atraviesan.
local OPCODE_REGION = 119
local SHOW_TIME = 5000

local title = nil
local hideEvent = nil

local function close()
  if hideEvent then
    removeEvent(hideEvent)
    hideEvent = nil
  end
  if title then
    if g_effects.cancelFade then g_effects.cancelFade(title) end
    title:destroy()
    title = nil
  end
end

local function onRegion(protocol, opcode, buffer)
  local region, language, top, bottom = buffer:match('^(%w+)|(%w*)|([^|]*)|([^|]*)$')
  if not region then return end
  close()
  title = g_ui.createWidget('RegionTitle', rootWidget)
  if language ~= 'pt' and language ~= 'en' then language = 'es' end
  title:getChildById('name'):setImageSource('/game_region/images/' .. region .. '_' .. language)
  title:getChildById('new'):setText(top)
  title:getChildById('info'):setText(bottom)
  title:raise()
  g_effects.fadeIn(title, 700)
  hideEvent = scheduleEvent(function()
    hideEvent = nil
    if title then
      g_effects.fadeOut(title, 900)
      hideEvent = scheduleEvent(close, 950)
    end
  end, SHOW_TIME)
end

function init()
  g_ui.importStyle('region')
  ProtocolGame.registerExtendedOpcode(OPCODE_REGION, onRegion)
  connect(g_game, { onGameEnd = close })
end

function terminate()
  ProtocolGame.unregisterExtendedOpcode(OPCODE_REGION)
  disconnect(g_game, { onGameEnd = close })
  close()
end
