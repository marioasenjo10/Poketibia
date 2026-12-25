-- Aviso al lanzar una Poke Ball (opcode 97, lo manda actions/scripts/poke/catch.lua):
--   catch|1|nombre|primera vez|experiencia|carta|cartas del album|total|tiene carta   captura (con su carta si es nueva)
--   catch|0|nombre                                                                    se ha escapado
-- Si llegan varios, salen en cola. Un clic lo cierra.

local CATCH_TIME, MISS_TIME = 5500, 2200
local queue = {}
local current, currentEvent = nil, nil

local function artwork(name)
  local path = '/game_pokedex/artwork/' .. name:lower() .. '.png'
  if g_resources.fileExists(path) then return path end
  path = '/game_pokedex/artwork/' .. name:lower():gsub('^shiny ', '') .. '.png'
  return g_resources.fileExists(path) and path or nil
end

local function thousands(n)
  return (tostring(math.floor(n)):reverse():gsub('(%d%d%d)', '%1.'):reverse():gsub('^%.', ''))
end

local showNext

local function close()
  removeEvent(currentEvent)
  currentEvent = nil
  if current then current:destroy() current = nil end
  showNext()
end

local function setArt(widget, name)
  local path = artwork(name)
  if path then widget:setImageSource(path) end
  widget:setVisible(path ~= nil)
end

local function build(d)
  if not d.caught then
    local toast = g_ui.createWidget('CatchMissToast', rootWidget)
    setArt(toast:getChildById('art'), d.name)
    toast:getChildById('header'):setText(tr('So close!'))
    toast:getChildById('info'):setText(tr('%s broke free.', d.name))
    return toast, MISS_TIME
  end
  local toast = g_ui.createWidget('CatchToast', rootWidget)
  setArt(toast:getChildById('art'), d.name)
  toast:getChildById('header'):setText(d.first and tr('NEW SPECIES!') or tr('CAUGHT!'))
  toast:getChildById('name'):setText(d.name)
  toast:getChildById('exp'):setText(tr('+%s exp', thousands(d.exp)))
  local info, card = toast:getChildById('info'), toast:getChildById('card')
  local image = d.card > 0 and string.format('/game_tcgcards/cards/low/%03d.png', d.card)
  if image and g_resources.fileExists(image) then
    card:setImageSource(image)
    info:setText(tr('You got its card!') .. '\n' .. tr('Collection: %d/%d', d.owned, d.total))
  else
    card:hide()
    card:setWidth(1)
    toast:setWidth(360)
    info:setText(d.first and not d.hasCard and tr('No card: the collection is from Kanto.') or '')
  end
  return toast, d.first and CATCH_TIME or 3500
end

showNext = function()
  if current or #queue == 0 then return end
  local toast, time = build(table.remove(queue, 1))
  current = toast
  toast:raise()
  toast.onMousePress = function() return true end
  toast.onMouseRelease = function() close() return true end
  g_effects.fadeIn(toast, 250)
  currentEvent = scheduleEvent(function()
    g_effects.fadeOut(toast, 300)
    currentEvent = scheduleEvent(close, 320)
  end, time)
end

function onCatchToast(rest)
  local f = {}
  for part in (rest .. '|'):gmatch('(.-)|') do f[#f + 1] = part end
  if not f[2] or f[2] == '' then return end
  -- los nombres salen del cadaver, en minusculas
  local name = f[2]:gsub('(%a)([%w\']*)', function(a, b) return a:upper() .. b end)
  queue[#queue + 1] = { caught = f[1] == '1', name = name, first = f[3] == '1', exp = tonumber(f[4]) or 0,
    card = tonumber(f[5]) or 0, owned = tonumber(f[6]) or 0, total = tonumber(f[7]) or 0, hasCard = f[8] == '1' }
  -- un fallo que aun se esta viendo no hace esperar a lo siguiente
  if current and current:getId() == 'catchMissToast' then return close() end
  showNext()
end

function clearCatchToasts()
  queue = {}
  removeEvent(currentEvent)
  currentEvent = nil
  if current then current:destroy() current = nil end
end

function initCatchToast()
  g_ui.importStyle('catchtoast')
end
