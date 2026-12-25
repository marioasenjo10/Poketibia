-- Torneos de cartas: inscripcion, cuadro y duelos en directo. Servidor: data/lib/core/tcgtournament.lua (opcode 98).
--   tour|estado|tipo|segundos|apuntado|jugadores|maximo|minimo|ronda|en el salon|admite prestadas|sin premios
--   tp|nombre|eliminado|soy yo      tprize|puesto|sobres|dinero      tnext|tipo|fecha      tmsg|aviso
--   tm|ronda|numero|nombre 1|nombre 2|premios 1|premios 2|ganador 0-2|en juego|mesa (9 = final)

local TW, TH = 1040, 640
local tourWindow, layer, clock = nil, nil, nil
local tour = nil
local message, messageUntil = '', 0
local deadline, timer, closedAt = 0, nil, -5000

local function send(text)
  ui.say('torneo ' .. text)
end

local function read(buffer)
  local t = { players = {}, rounds = {}, prizes = {} }
  for line in (buffer .. '\n'):gmatch('(.-)\n') do
    local p = ui.split(line)
    if p[1] == 'tour' then
      t.state, t.kind, t.seconds, t.joined = tonumber(p[2]) or 0, p[3], tonumber(p[4]) or 0, p[5] == '1'
      t.count, t.max, t.min, t.round = tonumber(p[6]) or 0, tonumber(p[7]) or 16, tonumber(p[8]) or 4, p[9]
      t.here, t.loan, t.test = p[10] == '1', p[11] == '1', p[12] == '1'
    elseif p[1] == 'tp' then
      t.players[#t.players + 1] = { name = p[2], out = p[3] == '1', me = p[4] == '1' }
      if p[4] == '1' then t.me = p[2] end
    elseif p[1] == 'tm' then
      local r = tonumber(p[2])
      t.rounds[r] = t.rounds[r] or {}
      t.rounds[r][tonumber(p[3])] = { names = { p[4], p[5] }, score = { p[6], p[7] }, winner = tonumber(p[8]) or 0, live = p[9] == '1', table = tonumber(p[10]) or 0 }
    elseif p[1] == 'tprize' then
      t.prizes[tonumber(p[2])] = { packs = tonumber(p[3]) or 0, money = tonumber(p[4]) or 0 }
    elseif p[1] == 'tnext' then
      t.nextKind, t.nextDate = p[2], p[3]
    end
  end
  return t
end

local function updateTimer()
  if timer then removeEvent(timer) timer = nil end
  if not tourWindow or not tour then return end
  local left = math.max(0, math.ceil((deadline - g_clock.millis()) / 1000))
  clock:setText((tour.state == 1 or tour.state == 2 or tour.state == 4) and string.format('%d:%02d', math.floor(left / 60), left % 60) or '')
  timer = scheduleEvent(updateTimer, 500)
end

local function statusText()
  if tour.state == 0 then
    return tour.nextDate and tr('Next: %s, %s', tour.nextKind, tour.nextDate) or tr('There are no tournaments scheduled')
  elseif tour.state == 1 then
    return tr('Sign-up open: it starts in')
  elseif tour.state == 2 then
    return tr('%s: the duels start in', tour.round)
  elseif tour.state == 3 then
    return tr('%s: duels in progress', tour.round)
  elseif tour.state == 4 then
    return tr('%s: break, it starts in', tour.round)
  end
  local final = tour.rounds[#tour.rounds] and tour.rounds[#tour.rounds][1]
  return tr('Champion: %s', final and final.names[final.winner] or '')
end

local ORDINALS = { '1.\186', '2.\186', '3.\186' }

local function prizeText()
  if tour.test then return tr('Test tournament, no prizes') end
  local parts = {}
  for place, prize in ipairs(tour.prizes) do
    local what = {}
    if prize.packs > 0 then what[#what + 1] = tr('%d pack(s)', prize.packs) end
    if prize.money > 0 then what[#what + 1] = money(prize.money) end
    parts[#parts + 1] = ORDINALS[place] .. ': ' .. table.concat(what, ' + ')
  end
  return tr('Prizes') .. '   ' .. table.concat(parts, '     ')
end

-- lista de apuntados, antes de empezar
local function drawPlayers(top)
  ui.label(layer, 24, top, 500, 24, tr('Signed up: %d of %d', tour.count, tour.max), { font = 'poppins-bold-16px', align = AlignLeftCenter })
  for i = 1, tour.max do
    local player = tour.players[i]
    local x, y = 24 + ((i - 1) % 2) * 246, top + 34 + math.floor((i - 1) / 2) * 44
    local box = ui.make('DuelBox', layer, x, y, 238, 38)
    box:setBackgroundColor(player and '#243040' or '#111820')
    if player then
      ui.label(box, 12, 0, 214, 38, player.name, { font = 'poppins-semibold-13px', color = player.me and '#f2c14e' or '#ffffff', align = AlignLeftCenter })
    end
  end
  local help = ui.make('DuelBox', layer, 540, top + 34, 476, 346)
  help:setBackgroundColor('#111820')
  ui.label(help, 20, 16, 436, 24, tr('How it works'), { font = 'poppins-bold-16px', align = AlignLeftCenter })
  local lines = {
    tr('Your active deck is used. It cannot be changed until the end.'),
    tour.loan and tr('Loaner decks are allowed.') or tr('Loaner decks are not allowed.'),
    tr('Stay in the hall: you will be seated at your table. If you are not here, you lose that duel.'),
    tr('First to take 3 prizes wins. 60 seconds per turn and 12 minutes per duel.'),
    tr('If you lose or have no duel, you can watch the others live.'),
    tr('It needs at least %d players. Third place gets a prize with 8 or more.', tour.min),
  }
  for i, text in ipairs(lines) do
    local dot = ui.make('DuelBox', help, 20, 57 + (i - 1) * 46, 6, 6)
    dot:setBackgroundColor('#f2c14e')
    ui.label(help, 38, 52 + (i - 1) * 46, 420, 40, text, { font = 'poppins-12px', wrap = true, align = AlignTopLeft })
  end
end

local function drawMatch(x, y, w, h, match, index, playing)
  local watchable = match.live and playing
  local box = ui.make(watchable and 'DuelButton' or 'DuelBox', layer, x, y, w, h)
  box:setBackgroundColor(match.live and '#17384f' or '#1f2935')
  if match.live then
    box:setBorderWidth(1)
    box:setBorderColor('#7fc4e8')
  end
  for side = 1, 2 do
    local name = match.names[side]
    local won = match.winner == side
    local color = name == '' and '#5b6b7d' or name == tour.me and '#f2c14e' or match.winner > 0 and not won and '#7f8b99' or '#ffffff'
    local text = name == '' and tr('To be decided') or name == '-' and tr('Free pass') or name
    if name == '-' then color = '#5b6b7d' end
    local ly = (side - 1) * (h / 2)
    ui.label(box, 10, ly, w - 74, h / 2, text, { font = won and 'poppins-semibold-13px' or 'poppins-12px', color = color, align = AlignLeftCenter })
    if match.winner > 0 and match.names[2] ~= '-' then
      ui.label(box, w - 34, ly, 24, h / 2, match.score[side], { font = 'poppins-semibold-13px', color = color, align = AlignRightCenter })
    end
  end
  if watchable then
    local tag = ui.make('DuelBox', box, w - 58, h / 2 - 12, 50, 24)
    tag:setBackgroundColor('#7fc4e8')
    ui.label(tag, 0, 2, 50, 20, tr('Watch'), { font = 'poppins-semibold-13px', color = '#10202c' })
    box:setTooltip(match.table == 9 and tr('Center table') or tr('Table %d', match.table))
    box.onClick = function()
      forgetLeftDuel()
      send('mirar ' .. index)
    end
  end
end

local function drawBracket(top)
  local rounds = #tour.rounds
  local colW = math.min(300, (TW - 48) / rounds)
  local w, area = colW - 24, 410
  local current = 1
  for r, matches in ipairs(tour.rounds) do
    if matches[1] and matches[1].names[1] ~= '' then current = r end
  end
  local names = { [1] = tr('Final'), [2] = tr('Semifinals'), [4] = tr('Quarterfinals'), [8] = tr('Round of 16') }
  local left = (TW - colW * rounds + 24) / 2
  for r, matches in ipairs(tour.rounds) do
    local x = left + (r - 1) * colW
    ui.label(layer, x, top, w, 22, names[#matches] or '', { font = 'poppins-semibold-13px', color = r == current and '#f2c14e' or '#b4c3d1' })
    local step = (area - 30) / #matches
    for i, match in ipairs(matches) do
      local y = top + 28 + step * (i - 0.5)
      if r > 1 then
        -- lineas desde los dos cruces de la ronda anterior
        local before = step / 2
        local bar = ui.make('DuelBox', layer, x - 13, y - before / 2, 2, before)
        bar:setBackgroundColor('#3a4756')
        ui.make('DuelBox', layer, x - 12, y - 1, 12, 2):setBackgroundColor('#3a4756')
        for _, dy in ipairs({ -before / 2, before / 2 }) do
          ui.make('DuelBox', layer, x - 24, y + dy - 1, 12, 2):setBackgroundColor('#3a4756')
        end
      end
      drawMatch(x, y - 21, w, 42, match, i, r == current)
    end
  end
end

local function draw()
  if not tourWindow or not tour then return end
  layer:destroyChildren()
  local top = ui.make('DuelBox', layer, 0, 0, TW, 50)
  top:setBackgroundColor('#202a36')
  ui.label(layer, 20, 12, 700, 26, tour.state > 0 and tour.kind or tr('Card tournaments'), { font = 'poppins-bold-16px', align = AlignLeftCenter })
  local close = ui.make('DuelButton', layer, TW - 104, 10, 88, 30)
  close:setBackgroundColor('#202a36')
  close.onClick = closeTourByUser
  ui.label(close, 0, 6, 88, 18, tr('Close'), { font = 'poppins-semibold-13px' })

  local status = ui.label(layer, 24, 60, 640, 34, statusText(), { font = 'poppins-bold-16px', color = '#f2c14e', align = AlignLeftCenter })
  clock = ui.label(layer, 24, 60, 100, 34, '', { font = 'poppins-bold-16px', align = AlignLeftCenter })
  clock:setMarginLeft(status:getMarginLeft() + status:getTextSize().width + 12)
  local note = g_clock.millis() < messageUntil and message or
    tour.state == 1 and (not tour.here and tr('Go to the Tournament Hall to sign up.') or tour.joined and tr('You are signed up.') or '') or
    tour.state == 3 and tr('Click a duel in progress to watch it.') or ''
  ui.label(layer, 24, 92, 760, 22, note, { font = 'poppins-semibold-13px', color = g_clock.millis() < messageUntil and '#ff9d94' or '#b4c3d1', align = AlignLeftCenter })

  if tour.state == 1 then
    local can = tour.joined or (tour.here and tour.count < tour.max)
    local join = ui.button(layer, TW - 224, 66, 200, 42, can and not tour.joined, function() send('apuntarse') end)
    if tour.joined then join.onClick = function() send('salir') end end
    ui.label(join, 0, 11, 200, 20, tour.joined and tr('Leave the tournament') or tr('Sign up'), { font = 'poppins-semibold-13px', color = can and not tour.joined and '#221a02' or '#b4c3d1' })
  end

  if #tour.rounds > 0 then
    drawBracket(126)
  elseif tour.state == 1 then
    drawPlayers(126)
  else
    ui.label(layer, 120, 230, TW - 240, 60, tr('Sign-up opens 15 minutes before, at the counter of the Tournament Hall: take the portal in the fishing area.'), { font = 'poppins-semibold-13px', wrap = true, color = '#b4c3d1' })
  end

  local line = ui.make('DuelBox', layer, 24, 568, TW - 48, 2)
  line:setBackgroundColor('#3a4756')
  ui.label(layer, 24, 582, TW - 48, 24, prizeText(), { font = 'poppins-semibold-13px', align = AlignLeftCenter })
  if tour.state > 0 and tour.nextDate then
    ui.label(layer, 24, 606, TW - 48, 20, tr('Next: %s, %s', tour.nextKind, tour.nextDate), { color = '#b4c3d1', align = AlignLeftCenter })
  end
  updateTimer()
end

local function openWindow()
  if tourWindow then return end
  tourWindow = g_ui.createWidget('DuelBetWindow', rootWidget)
  tourWindow:setSize({ width = TW, height = TH })
  layer = ui.make('DuelBox', tourWindow, 0, 0, TW, TH)
  layer:setBackgroundColor('#00000000')
  layer:breakAnchors()
  layer:fill('parent')
  tourWindow.onEscape = function() closeTourByUser() end
  tourWindow:raise()
  tourWindow:focus()
end

function closeTour()
  if timer then removeEvent(timer) timer = nil end
  if tourWindow then tourWindow:destroy() tourWindow = nil end
  layer, clock, tour = nil, nil, nil
end

-- con un clic o una tecla: tambien se avisa al servidor para que deje de mandar el cuadro
function closeTourByUser()
  closedAt = g_clock.millis()
  send('cerrar')
  addEvent(closeTour)
end

-- devuelve true si el mensaje era del torneo
function onTourMessage(kind, buffer)
  if kind == 'tour' then
    -- un mensaje que ya venia de camino al cerrar no la vuelve a abrir
    if not tourWindow and g_clock.millis() - closedAt < 1000 then return true end
    tour = read(buffer)
    deadline = g_clock.millis() + tour.seconds * 1000
    ui.atFullSize(function()
      openWindow()
      draw()
    end)
  elseif kind == 'tmsg' then
    message, messageUntil = ui.split(buffer)[2] or '', g_clock.millis() + 6000
    ui.atFullSize(draw)
    if tourWindow then
      scheduleEvent(function() ui.atFullSize(draw) end, 6100)
    else
      modules.game_textmessage.displayFailureMessage(message)
    end
  else
    return false
  end
  return true
end
