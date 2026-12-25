-- Clasificatorias: aviso de la cola (siempre visible mientras se busca) y ventana de "rival encontrado".
-- Servidor: data/lib/core/tcgranked.lua. La pestana con el Elo y el ranking esta en modules/game_tcgcards.
--   rqueue|0 fuera, 1 buscando, 2 en pausa|segundos      rfound|elo del rival|segundos|1 si puntua      rclose
--   rmsg|aviso (se ensena en la pestana de clasificatorias)

local pill, pillText, found, foundText = nil, nil, nil, nil
local since, foundUntil, state = 0, 0, 0
local timer = nil
local accepted = false

local function send(text)
  ui.say('clasificatoria ' .. text)
end

local function closeFound()
  if found then found:destroy() found = nil end
end

local function updateQueue()
  if timer then removeEvent(timer) timer = nil end
  local now = g_clock.millis()
  if pill then
    local seconds = math.max(0, math.floor((now - since) / 1000))
    local clock = string.format('%d:%02d', math.floor(seconds / 60), seconds % 60)
    pillText:setText(state == 2 and tr('Ranked paused: go to a safe area') or tr('Searching ranked match %s', clock))
  end
  if found then
    local left = math.max(0, math.ceil((foundUntil - now) / 1000))
    foundText:setText(accepted and tr('Waiting for your rival (%d)', left) or tr('You have %d seconds to accept', left))
  end
  if pill or found then timer = scheduleEvent(updateQueue, 500) end
end

local function box(width, height, top)
  local widget = g_ui.createWidget('DuelPopup', rootWidget)
  widget:setSize({ width = width, height = height })
  widget:addAnchor(AnchorTop, 'parent', AnchorTop)
  widget:addAnchor(AnchorHorizontalCenter, 'parent', AnchorHorizontalCenter)
  widget:setMarginTop(top)
  return widget
end

local function onQueue(newState, seconds)
  state = newState
  since = g_clock.millis() - seconds * 1000
  if state == 0 then
    if pill then pill:destroy() pill = nil end
  elseif not pill then
    ui.atFullSize(function()
      pill = box(360, 34, 64)
      pillText = ui.label(pill, 14, 0, 250, 34, '', { font = 'poppins-semibold-13px', align = AlignLeftCenter })
      local leave = ui.button(pill, 268, 4, 84, 26, false, function() send('salir') end)
      ui.label(leave, 0, 4, 84, 18, tr('Leave'), { color = '#ff9d94' })
    end)
  end
  if modules.game_tcgcards and modules.game_tcgcards.onRankedQueue then
    modules.game_tcgcards.onRankedQueue(state)
  end
  updateQueue()
end

local function onFound(elo, seconds, counts)
  closeFound()
  accepted = false
  foundUntil = g_clock.millis() + seconds * 1000
  ui.atFullSize(function()
    found = box(360, 164, 110)
    ui.label(found, 0, 14, 360, 26, tr('Rival found'), { font = 'poppins-bold-16px', color = '#f2c14e' })
    ui.label(found, 10, 44, 340, 20, tr('Elo %d', elo) .. (counts and '' or ' - ' .. tr('test match, no points')), { font = 'poppins-semibold-13px' })
    foundText = ui.label(found, 10, 68, 340, 20, '', { color = '#b4c3d1' })
    local yes, no
    yes = ui.button(found, 24, 108, 150, 38, true, function()
      if accepted then return end
      accepted = true
      send('aceptar')
      yes:setVisible(false)
      no:setVisible(false)
      updateQueue()
    end)
    ui.label(yes, 0, 9, 150, 20, tr('Accept'), { font = 'poppins-semibold-13px', color = '#221a02' })
    no = ui.button(found, 186, 108, 150, 38, false, function() send('rechazar') end)
    ui.label(no, 0, 9, 150, 20, tr('Reject'), { font = 'poppins-semibold-13px' })
  end)
  found:raise()
  updateQueue()
end

function closeQueue()
  closeFound()
  if pill then pill:destroy() pill = nil end
  if timer then removeEvent(timer) timer = nil end
  state = 0
end

-- devuelve true si el mensaje era de la cola
function onQueueMessage(kind, buffer)
  local p = ui.split(buffer)
  if kind == 'rqueue' then
    onQueue(tonumber(p[2]) or 0, tonumber(p[3]) or 0)
  elseif kind == 'rfound' then
    onFound(tonumber(p[2]) or 0, tonumber(p[3]) or 20, p[4] == '1')
  elseif kind == 'rclose' then
    closeFound()
  elseif kind == 'rmsg' then
    modules.game_tcgcards.onRankedMessage(p[2] or '')
  else
    return false
  end
  return true
end
