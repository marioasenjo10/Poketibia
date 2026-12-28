-- Duelo de cartas TCG: dibuja lo que manda el servidor (data/lib/core/tcgduelnet.lua, opcode 98) y envia las jugadas.
-- El servidor decide todo; aqui no hay reglas. Imagenes y datos de las cartas: modules/game_tcgcards.
-- Ordenes: talkaction "tcgduelo ..." (g_game.talk solo funciona dentro de un clic).
--
-- Mensaje: una linea por dato, campos separados por |
--   state|id|mi turno|me toca|segundos|numero de turno|estadio      side|1 yo 2 rival|nombre|baraja|descarte|ultima|premios|mano
--   mon|lado|casilla|carta|PS|PS max|energia|estados|herramienta     hand|carta~se puede~motivo;...
--   act|orden|tipo|carta|ataque|se puede|motivo|coste                ask|texto|se puede pasar     opt|n|carta|texto|lado
--   show|attack, ability, ko, evolve o cond|lado|casilla|carta|carta de antes o estado   (jugada que se anima)
--   show|coin|lado|1 al acabar el turno|1 cara 0 cruz      show|prize|lado|numero de premio|carta (0: no se sabe)
--   hit|lado|casilla|dano|0 suelto 1 ataque 2 con debilidad|carta|carta que ataca
--       log|0/1/2|texto      over|1 gano|motivo      invite|nombre|segundos|1 si es un intercambio      none
--   ranked|mi elo|elo del rival|1 si puntua      elo|puntos|elo|rango antes|rango ahora   (clasificatorias)
--   title|ronda del torneo      watch|ganador   (lo ve alguien del publico: sin manos ni jugadas; ver tcgtour.lua)
--   stake|win/back/lose|poke/card/money|nombre o carta|cantidad|icono   (con over: que se gana o se pierde)
-- La mesa de apuestas (mensajes bet..., bpicks..., bfree..., betend) esta en tcgbet.lua.

local OPCODE = 98
local W, H = 1240, 820
local MAT_X, MAT_Y = 0, 50

local ENERGY_COLORS = { Planta = '#6cc36a', Fuego = '#f08a4b', Agua = '#6fb4f0', Rayo = '#f2c14e', Lucha = '#c98a5a', Oscura = '#8a86a8', Incolora = '#d9dee6' }
local CONDITIONS = { psn = '#b06ad0', brn = '#f08a4b', slp = '#7f95ad', par = '#f2c14e', cnf = '#e07aa8' }

window = nil
local board, panel, popup, fxLayer
local returnButton, inviteWindow, inviteEvent
local scale = 1
local view = nil          -- ultimo estado recibido
local selected = nil      -- posicion de la carta de la mano elegida
local deadline = 0
local clockLabel, clockEvent
local previewImage
local queue, queueEvent = {}, nil -- jugadas recibidas que esperan a que acabe de verse la anterior
local tossed = nil               -- jugada de la cola cuyas monedas ya se han tirado
local popupAt, popupEvent = 0, nil -- cuando pueden salir la pregunta o el resultado
local leftDuel = nil      -- duelo de otros que se ha dejado de mirar

-- ===================== Ayudas =====================
local function say(text)
  g_game.talk('tcgduelo ' .. text)
end

local function cards()
  return modules.game_tcgcards.tcgCards or {}
end

local function cardImage(n)
  local path = string.format('/game_tcgcards/cards/low/%03d.png', n)
  if g_resources.fileExists(path) then return path end
  return '/game_tcgcards/images/back'
end

local function px(value)
  return math.floor(value * scale + 0.5)
end

local function place(widget, x, y, w, h)
  widget:breakAnchors()
  widget:addAnchor(AnchorTop, 'parent', AnchorTop)
  widget:addAnchor(AnchorLeft, 'parent', AnchorLeft)
  widget:setMarginLeft(px(x))
  widget:setMarginTop(px(y))
  widget:setSize({ width = px(w), height = px(h) })
  return widget
end

local function make(style, parent, x, y, w, h)
  return place(g_ui.createWidget(style, parent), x, y, w, h)
end

local function label(parent, x, y, w, h, text, options)
  options = options or {}
  local widget = make('DuelLabel', parent, x, y, w, h)
  if options.font then widget:setFont(options.font) end
  if options.color then widget:setColor(options.color) end
  if options.align then widget:setTextAlign(options.align) end
  if options.wrap then widget:setTextWrap(true) end
  widget:setText(text)
  return widget
end

local function button(parent, x, y, w, h, enabled, callback)
  local widget = make('DuelButton', parent, x, y, w, h)
  if enabled then
    widget:setBackgroundColor('#f2c14e')
    widget:setBorderColor('#f2c14e')
    widget.onClick = callback
  end
  return widget
end

local function showPreview(n)
  if previewImage and n and n > 0 then
    previewImage:setImageSource(cardImage(n))
  end
end

local function previewOnHover(widget, n)
  widget.onHoverChange = function(_, hovered)
    if hovered then showPreview(n) elseif view then showPreview(view.previewCard) end
  end
end

local function typeOf(n)
  local card = cards()[n]
  return card and card.types and card.types[1] or 'Incolora'
end

function pokemonIcon(name)
  local path = '/game_pokemonbar/bar_icon/' .. (name or ''):lower() .. '.png'
  return name ~= '' and g_resources.fileExists(path) and path or nil
end

-- rangos de las clasificatorias (tcgranked.lua del servidor)
function rankName(rank)
  return ({ 'Pok\233 Ball', 'Super Ball', 'Ultra Ball', 'Master Ball' })[rank] or ''
end

function money(n)
  local text = tostring(math.floor(tonumber(n) or 0)):reverse():gsub('(%d%d%d)', '%1.'):reverse()
  return '$' .. text:gsub('^%.', '')
end

-- ===================== Leer el mensaje =====================
local function split(line)
  local parts = {}
  for part in (line .. '|'):gmatch('(.-)|') do parts[#parts + 1] = part end
  return parts
end

local function parse(buffer)
  local v = { sides = { {}, {} }, mons = { {}, {} }, hand = {}, acts = {}, options = {}, hits = {}, shows = {}, log = {}, stakes = {} }
  for line in (buffer .. '\n'):gmatch('(.-)\n') do
    local p = split(line)
    local kind = p[1]
    if kind == 'state' then
      v.id, v.myTurn, v.waiting = tonumber(p[2]), p[3] == '1', p[4] == '1'
      v.seconds, v.turnNo, v.stadium = tonumber(p[5]) or 0, tonumber(p[6]) or 0, tonumber(p[7]) or 0
    elseif kind == 'side' then
      v.sides[tonumber(p[2])] = { name = p[3], deck = tonumber(p[4]), discard = tonumber(p[5]), top = tonumber(p[6]), prizes = tonumber(p[7]), hand = tonumber(p[8]) }
    elseif kind == 'mon' then
      v.mons[tonumber(p[2])][tonumber(p[3])] = { n = tonumber(p[4]), left = tonumber(p[5]), hp = tonumber(p[6]), energy = tonumber(p[7]), conds = p[8] or '', tool = tonumber(p[9]) or 0 }
    elseif kind == 'hand' then
      for entry in (p[2] or ''):gmatch('[^;]+') do
        local n, ok, why = entry:match('^(%d+)~(%d)~(.*)$')
        if n then v.hand[#v.hand + 1] = { n = tonumber(n), ok = ok == '1', why = why } end
      end
    elseif kind == 'act' then
      v.acts[#v.acts + 1] = { order = p[2], kind = p[3], n = tonumber(p[4]), index = tonumber(p[5]), ok = p[6] == '1', why = p[7] or '', cost = tonumber(p[8]) }
    elseif kind == 'ask' then
      v.ask = { text = p[2], pass = p[3] == '1' }
    elseif kind == 'opt' then
      v.options[#v.options + 1] = { index = tonumber(p[2]), n = tonumber(p[3]), text = p[4] or '', side = tonumber(p[5]) or 0 }
    elseif kind == 'hit' then
      v.hits[#v.hits + 1] = { side = tonumber(p[2]), slot = tonumber(p[3]), amount = tonumber(p[4]), kind = tonumber(p[5]) or 0, n = tonumber(p[6]) or 0, by = tonumber(p[7]) or 0 }
    elseif kind == 'show' then
      v.shows[#v.shows + 1] = { kind = p[2], side = tonumber(p[3]), slot = tonumber(p[4]), n = tonumber(p[5]) or 0, extra = p[6] or '' }
    elseif kind == 'log' then
      v.log[#v.log + 1] = { side = tonumber(p[2]), text = p[3] or '' }
    elseif kind == 'over' then
      v.over = { won = p[2] == '1', reason = p[3] or '' }
    elseif kind == 'ranked' then
      v.ranked = { mine = tonumber(p[2]), rival = tonumber(p[3]), counts = p[4] == '1' }
    elseif kind == 'elo' then
      v.elo = { change = tonumber(p[2]) or 0, now = tonumber(p[3]) or 0, before = tonumber(p[4]) or 1, rank = tonumber(p[5]) or 1 }
    elseif kind == 'title' then
      v.title = p[2]
    elseif kind == 'watch' then
      v.watch = true
    elseif kind == 'stake' then
      v.stakes[#v.stakes + 1] = { group = p[2], kind = p[3], name = p[4], count = tonumber(p[5]) or 1, icon = p[6] or '' }
    end
  end
  return v
end

-- ===================== Tapete =====================
-- bola de energia con borde blanco (images/dot.png es un circulo blanco que se tine)
local function dot(x, y, size, color)
  make('DuelImage', board, x, y, size, size):setImageSource('/game_tcgduel/images/dot')
  local inside = make('DuelImage', board, x + 2, y + 2, size - 4, size - 4)
  inside:setImageSource('/game_tcgduel/images/dot')
  inside:setImageColor(color)
end

local monPieces = { {}, {} }

-- casilla de un Pokemon: 1 el activo, 2 a 6 la banca
local function slotRect(side, slot)
  if slot == 1 then
    return 420, side == 1 and 306 or 146, 100, 138
  end
  return 252 + 90 * (slot - 2), side == 1 and 467 or 18, 76, 105
end

local function pile(x, y, w, h, image, text, color)
  local widget = make('DuelImage', board, MAT_X + x, MAT_Y + y, w, h)
  widget:setImageSource(image)
  widget:setBorderWidth(2)
  widget:setBorderColor(color)
  if text then
    local bar = make('DuelBox', board, MAT_X + x, MAT_Y + y + h - 20, w, 18)
    bar:setOpacity(0.92)
    label(board, MAT_X + x, MAT_Y + y + h - 20, w, 18, text)
  end
end

local function drawMon(side, slot, mon)
  local x, y, w, h = slotRect(side, slot)
  x, y = x + MAT_X, y + MAT_Y
  local card = make('DuelCard', board, x, y, w, h)
  card:setImageSource(cardImage(mon.n))
  previewOnHover(card, mon.n)
  -- envenenado, quemado, dormido...: la carta se tine y lleva el borde de ese color
  local tint = CONDITIONS[mon.conds:match('%a+$') or '']
  if tint then
    local wash = make('DuelBox', board, x, y, w, h)
    wash:setBackgroundColor(tint)
    wash:setOpacity(0.24)
    card:setBorderWidth(3)
    card:setBorderColor(tint)
  end
  -- PS
  make('DuelBox', board, x, y + h - 24, w, 24)
  label(board, x, y + h - 24, w, 17, mon.left .. ' / ' .. mon.hp)
  local back = make('DuelBox', board, x + 5, y + h - 7, w - 10, 4)
  back:setBackgroundColor('#5b6473')
  local part = mon.hp > 0 and mon.left / mon.hp or 0
  if part > 0 then
    local bar = make('DuelBox', board, x + 5, y + h - 7, (w - 10) * part, 4)
    bar:setBackgroundColor(part > 0.5 and '#43c46b' or part > 0.25 and '#f2c14e' or '#e4525b')
  end
  -- energia: bolas al lado del activo; en la banca, un numero
  local color = ENERGY_COLORS[typeOf(mon.n)] or '#d88ad8'
  if mon.energy > 0 then
    if slot == 1 then
      for i = 1, math.min(mon.energy, 8) do
        dot(x + w + 14 + 21 * ((i - 1) % 4), y + 54 + 21 * math.floor((i - 1) / 4), 18, color)
      end
    else
      dot(x + w - 18, y - 6, 24, color)
      label(board, x + w - 18, y - 5, 24, 22, tostring(mon.energy), { color = '#111820' })
    end
  end
  -- estados y herramienta
  local row = 0
  local names = { psn = tr('Poisoned'), brn = tr('Burned'), slp = tr('Asleep'), par = tr('Paralyzed'), cnf = tr('Confused') }
  for cond in mon.conds:gmatch('%a+') do
    local tag = make('DuelBox', board, x - 88, y + 30 + row * 21, 82, 18)
    tag:setBackgroundColor(CONDITIONS[cond] or '#5b6473')
    label(board, x - 88, y + 30 + row * 21, 82, 18, names[cond] or cond, { color = '#111820' })
    row = row + 1
  end
  if mon.tool > 0 then
    local tool = make('DuelCard', board, x - 6, y - 6, 26, 36)
    tool:setImageSource(cardImage(mon.tool))
    previewOnHover(tool, mon.tool)
  end
end

local function drawSide(side)
  local info = view.sides[side]
  if not info.name then return end
  local back = '/game_tcgcards/images/back'
  local color = side == 1 and '#d9bd82' or '#7fc4e8'
  local deckX, deckY, dropX, dropY = 24, 135, 24, 18
  if side == 1 then deckX, deckY, dropX, dropY = 840, 350, 840, 467 end
  if info.deck > 0 then pile(deckX, deckY, 76, 105, back, tr('Deck %d', info.deck), color) end
  if info.discard > 0 then
    pile(dropX, dropY, 76, 105, cardImage(info.top), tr('Discard %d', info.discard), color)
  end
  for i = 1, info.prizes do
    if side == 1 then
      pile(26, 486 - 92 * (i - 1), 64, 86, back, nil, color)
    else
      pile(850, 18 + 92 * (i - 1), 64, 86, back, nil, color)
    end
  end
  local nameX, nameY = 112, 18
  if side == 1 then nameX, nameY = 700, 542 end
  local align = side == 1 and AlignRightCenter or AlignLeftCenter
  label(board, MAT_X + nameX, MAT_Y + nameY, 130, 24, info.name, { font = #info.name > 11 and 'poppins-semibold-13px' or 'poppins-bold-16px', color = side == 1 and '#f2d08a' or '#a9d8f5', align = align })
  label(board, MAT_X + nameX, MAT_Y + (side == 1 and 480 or 88), 130, 18, tr('Hand: %d', info.hand), { color = '#b4c3d1', align = align })
  for slot, mon in pairs(view.mons[side]) do
    local first = board:getChildCount() + 1
    drawMon(side, slot, mon)
    -- piezas de la carta y su sitio, para moverlas todas a la vez en las animaciones
    local pieces = {}
    for i = first, board:getChildCount() do
      local piece = board:getChildByIndex(i)
      pieces[#pieces + 1] = { widget = piece, left = piece:getMarginLeft(), top = piece:getMarginTop() }
    end
    monPieces[side][slot] = pieces
  end
end

local function drawHand()
  if view.watch then
    label(board, 0, 700, 940, 30, tr('You are watching this duel. Nobody can see the hands.'), { font = 'poppins-semibold-13px', color = '#b4c3d1' })
    return
  end
  local count = #view.hand
  if count == 0 then return end
  local w, h = 110, 152
  local step = math.min(w + 14, (940 - 40 - w) / math.max(1, count - 1))
  local x = (940 - (step * (count - 1) + w)) / 2
  for i, entry in ipairs(view.hand) do
    local up = selected == i and 8 or 0
    local card = make('DuelCard', board, x + step * (i - 1), 654 - up, w, h)
    card:setImageSource(cardImage(entry.n))
    card:setOpacity((entry.ok or not view.myTurn) and 1 or 0.55)
    if selected == i then
      card:setBorderWidth(3)
      card:setBorderColor('#f2c14e')
    end
    previewOnHover(card, entry.n)
    card.onClick = function()
      selected = selected ~= i and i or nil
      addEvent(render)
    end
  end
end

-- ===================== Panel de la derecha =====================
local PX = 958

local rowHeight = 52 -- mas bajo si hay muchas acciones

local function actionButton(y, act, title, right, sub, tooltip)
  local h = rowHeight - 6
  local widget = button(panel, PX, y, 264, h, act.ok, function() say(act.order) end)
  local color = act.ok and '#221a02' or '#b4c3d1'
  label(widget, 10, 4, 190, 20, title, { font = 'poppins-semibold-13px', color = color, align = AlignLeftCenter })
  label(widget, 200, 4, 54, 20, right or '', { font = 'poppins-semibold-13px', color = color, align = AlignRightCenter })
  if h >= 40 then
    label(widget, 10, 24, 246, 17, (not act.ok and act.why ~= '') and act.why or sub, { color = color, align = AlignLeftCenter })
  end
  if tooltip and tooltip ~= '' then widget:setTooltip(tooltip) end
  return y + h + 6
end

local function drawActions(y)
  rowHeight = math.min(52, math.floor(268 / math.max(1, #view.acts)))
  for _, act in ipairs(view.acts) do
    local card = cards()[act.n] or {}
    if act.kind == 'attack' then
      local attack = card.attacks and card.attacks[act.index] or {}
      y = actionButton(y, act, attack.name or '?', attack.damage or '', tr('Energy: %d', act.cost or 0), attack.effect)
    elseif act.kind == 'ability' then
      local ability = card.abilities and card.abilities[1] or {}
      y = actionButton(y, act, ability.name or '?', '', tr('Ability of %s', card.name or ''), ability.effect)
    elseif act.kind == 'retreat' then
      y = actionButton(y, act, tr('Retreat'), '', tr('Energy: %d', act.cost or 0))
    elseif act.kind == 'stadium' then
      y = actionButton(y, act, card.name or '?', '', tr('1 energy for 1 card'), card.effect)
    end
  end
  return y
end

local function cardText(card)
  if card.effect and card.effect ~= '' then return card.effect end
  if card.evolveFrom then return tr('Evolves from %s', card.evolveFrom) end
  return tr('Basic Pokemon: goes to your bench.')
end

local function drawPanel()
  panel:destroyChildren()
  local side = make('DuelBox', panel, 940, 50, 298, 768)
  side:setBackgroundColor('#1a222c')
  local entry = selected and view.hand[selected]
  local active = view.mons[1][1] or view.mons[2][1]
  view.previewCard = entry and entry.n or active and active.n or 0
  previewImage = make('DuelImage', panel, 1010, 62, 160, 220)
  previewImage:setImageSource(view.previewCard > 0 and cardImage(view.previewCard) or '/game_tcgcards/images/back')

  local y = 292
  if entry then
    local card = cards()[entry.n] or {}
    label(panel, PX, y, 264, 128, cardText(card), { wrap = true, align = AlignTopLeft, font = 'poppins-12px' })
    y = y + 132
    rowHeight = 52
    local index = selected
    actionButton(y, { ok = entry.ok, why = entry.why, order = 'mano ' .. index .. ' ' .. entry.n }, tr('Play card'), '', card.name or '')
    local back = button(panel, PX, y + 52, 264, 32, false)
    back.onClick = function() selected = nil addEvent(render) end
    label(back, 0, 6, 264, 20, tr('Back to my active'))
  else
    drawActions(y)
  end

  local finish = make('DuelButton', panel, PX, 566, 264, 40)
  finish:setVisible(not view.over)
  local canEnd = view.myTurn and view.waiting and not view.ask and not view.over and view.turnNo > 0
  finish:setBackgroundColor(canEnd and '#3a6fd0' or '#2a3542')
  if canEnd then finish.onClick = function() selected = nil say('fin') end end
  label(finish, 0, 10, 264, 20, canEnd and tr('End turn') or view.over and '' or view.watch and tr('Watching') or view.waiting and tr('Choose') or tr('Waiting for your rival'), { font = 'poppins-semibold-13px', color = canEnd and '#ffffff' or '#b4c3d1' })

  local line = make('DuelBox', panel, 940, 616, 298, 2)
  line:setBackgroundColor('#3a4756')
  -- jugadas: las ultimas que quepan
  local rows = {}
  for i = math.max(1, #view.log - 9), #view.log do rows[#rows + 1] = view.log[i] end
  for i, row in ipairs(rows) do
    label(panel, PX, 624 + (i - 1) * 18, 270, 17, row.text, { align = AlignLeftCenter, color = row.side == 1 and '#f2d08a' or row.side == 2 and '#a9d8f5' or '#e8edf4' })
  end
end

-- ===================== Preguntas y final =====================
-- final con apuesta: que se gana, que vuelve y que se pierde
local STAKE_GROUPS = {
  { 'win', '#f2c14e', function() return tr('You win from the bet') end },
  { 'back', '#8cc4f5', function() return tr('You get back') end },
  { 'lose', '#ff9d94', function() return tr('You lose from the bet') end },
}

function drawStakes()
  local groups, rows = {}, 0
  local columns = #view.stakes > 21 and 9 or 7
  for _, info in ipairs(STAKE_GROUPS) do
    local list = {}
    for _, stake in ipairs(view.stakes) do
      if stake.group == info[1] then list[#list + 1] = stake end
    end
    if #list > 0 then
      groups[#groups + 1] = { info = info, list = list }
      rows = rows + math.ceil(#list / columns)
    end
  end
  local h = 170 + 26 * #groups + 92 * rows
  local w = 52 + 84 * columns
  popup = make('DuelPopup', window, (940 - w) / 2, math.max(56, 345 - h / 2), w, h)
  popup:setBorderColor(view.over.won and '#f2c14e' or '#7f95ad')
  label(popup, 0, 18, w, 36, view.over.won and tr('You win!') or tr('You lose'), { font = 'poppins-bold-26px', color = view.over.won and '#f2c14e' or '#ffffff' })
  label(popup, 20, 56, w - 40, 22, view.over.reason, { font = 'poppins-semibold-13px' })
  local y = 92
  for _, group in ipairs(groups) do
    label(popup, 26, y, w - 52, 20, group.info[3](), { font = 'poppins-semibold-13px', color = group.info[2], align = AlignLeftCenter })
    y = y + 26
    for i, stake in ipairs(group.list) do
      drawStake(popup, 26 + 84 * ((i - 1) % columns), y + 92 * math.floor((i - 1) / columns), stake)
    end
    y = y + 92 * math.ceil(#group.list / columns)
  end
  local close = button(popup, w / 2 - 70, h - 54, 140, 38, true, function() hide() end)
  label(close, 0, 9, 140, 20, tr('Close'), { font = 'poppins-semibold-13px', color = '#221a02' })
end

-- una cosa apostada: dibujo de 78x66 y su nombre debajo
function drawStake(parent, x, y, stake)
  local box = make('DuelBox', parent, x, y, 78, 66)
  if stake.kind == 'card' then
    local n = tonumber(stake.name)
    make('DuelImage', parent, x + 17, y + 2, 44, 62):setImageSource(cardImage(n))
    label(parent, x - 3, y + 68, 84, 16, (stake.count > 1 and stake.count .. 'x ' or '') .. ((cards()[n] or {}).name or '?'))
  elseif stake.kind == 'poke' then
    local icon = pokemonIcon(stake.icon)
    if icon then make('DuelImage', parent, x + 15, y + 9, 48, 48):setImageSource(icon) end
    label(parent, x - 3, y + 68, 84, 16, stake.name)
  else
    label(parent, x, y, 78, 66, '$', { font = 'poppins-bold-26px', color = '#f2c14e' })
    label(parent, x - 3, y + 68, 84, 16, money(stake.count))
  end
  return box
end

local function drawPopup()
  if popup then
    popup:destroy()
    popup = nil
  end
  if not window or not view then return end
  -- las preguntas y el resultado esperan a que se vea la jugada
  if popupEvent then removeEvent(popupEvent) popupEvent = nil end
  local wait = popupAt - g_clock.millis()
  if wait > 0 and (view.over or view.ask) then
    popupEvent = scheduleEvent(function() popupEvent = nil drawPopup() end, wait)
    return
  end
  if view.over and view.watch then
    popup = make('DuelPopup', window, 270, 260, 400, 180)
    label(popup, 0, 26, 400, 36, tr('Duel over'), { font = 'poppins-bold-26px', color = '#f2c14e' })
    label(popup, 20, 70, 360, 40, view.over.reason, { font = 'poppins-semibold-13px', wrap = true })
    local close = button(popup, 130, 122, 140, 38, true, function() hide() end)
    label(close, 0, 9, 140, 20, tr('Close'), { font = 'poppins-semibold-13px', color = '#221a02' })
    return
  end
  if view.over then
    if #view.stakes > 0 then return drawStakes() end
    local extra = view.elo and 92 or 0
    popup = make('DuelPopup', window, 270, 260 - extra / 2, 400, 190 + extra)
    popup:setBorderColor(view.over.won and '#f2c14e' or '#7f95ad')
    label(popup, 0, 26, 400, 36, view.over.won and tr('You win!') or tr('You lose'), { font = 'poppins-bold-26px', color = view.over.won and '#f2c14e' or '#ffffff' })
    label(popup, 20, 74, 360, 40, view.over.reason, { font = 'poppins-semibold-13px', wrap = true })
    if view.elo then
      local elo = view.elo
      make('DuelImage', popup, 78, 118, 72, 72):setImageSource('/game_tcgcards/images/rank' .. elo.rank)
      label(popup, 166, 118, 220, 34, (elo.change >= 0 and '+' or '') .. elo.change, { font = 'poppins-bold-26px', color = elo.change >= 0 and '#5fd08a' or '#ff9d94', align = AlignLeftCenter })
      label(popup, 166, 152, 220, 20, tr('Elo %d', elo.now) .. ' - ' .. rankName(elo.rank), { font = 'poppins-semibold-13px', align = AlignLeftCenter })
      if elo.rank ~= elo.before then
        label(popup, 166, 172, 220, 18, elo.rank > elo.before and tr('You go up a rank!') or tr('You go down a rank'), { color = elo.rank > elo.before and '#f2c14e' or '#b4c3d1', align = AlignLeftCenter })
      end
    end
    local close = button(popup, 130, 128 + extra, 140, 38, true, function() hide() end)
    label(close, 0, 9, 140, 20, tr('Close'), { font = 'poppins-semibold-13px', color = '#221a02' })
    return
  end
  if not view.ask then return end
  local count = #view.options
  local columns = math.min(9, math.max(3, count))
  local rows = math.ceil(count / columns)
  local cw, ch = 84, 116
  if rows > 2 then cw, ch = 70, 97 end
  local w = columns * (cw + 10) + 30
  local h = 52 + rows * (ch + 28) + (view.ask.pass and 48 or 6)
  popup = make('DuelPopup', window, (940 - w) / 2, math.max(56, 345 - h / 2), w, h)
  label(popup, 10, 12, w - 20, 24, view.ask.text, { font = 'poppins-semibold-13px' })
  for i, option in ipairs(view.options) do
    local x = 20 + ((i - 1) % columns) * (cw + 10)
    local y = 46 + math.floor((i - 1) / columns) * (ch + 28)
    local card = make('DuelCard', popup, x, y, cw, ch)
    card:setImageSource(cardImage(option.n))
    card:setBorderWidth(2)
    card:setBorderColor(option.side == 2 and '#7fc4e8' or '#d9bd82')
    previewOnHover(card, option.n)
    card.onClick = function() say('elegir ' .. option.index) end
    if option.text ~= '' then label(popup, x - 5, y + ch + 3, cw + 10, 17, option.text) end
  end
  if view.ask.pass then
    local pass = make('DuelButton', popup, (w - 160) / 2, h - 44, 160, 34)
    pass.onClick = function() say('elegir 0') end
    label(pass, 0, 7, 160, 20, tr('Choose none'), { font = 'poppins-semibold-13px' })
  end
end

-- ===================== Animaciones =====================
-- Todo va en fxLayer (encima del tapete, debajo de las preguntas), asi no se borra al llegar la jugada siguiente.
-- images/fx_*.png: 10 dibujos de 176x176 en fila, sacados de los efectos del juego.
local FX_FRAMES, FX_SIZE = 10, 176
local FX = {
  Planta = { 'planta', '#7be07a' }, Fuego = { 'fuego', '#ff9a4d' }, Agua = { 'agua', '#6fc0ff' }, Rayo = { 'rayo', '#ffe066' },
  Lucha = { 'lucha', '#f0a868' }, Oscura = { 'oscura', '#a78bfa' }, Incolora = { 'incolora', '#f4f6fa' },
}
local FX_COLUMN = { fuego = true, agua = true, dragon = true } -- columnas: se apoyan en el pie de la carta
local FX_PSYCHIC, FX_DRAGON = { 'psiquico', '#e39bff' }, { 'dragon', '#9f8bff' }

local anims, animEvent = {}, nil

local function effectOf(n)
  local kind = typeOf(n)
  -- estos dos llevan tilde: se miran por el principio
  return FX[kind] or kind:find('^Drag') and FX_DRAGON or FX_PSYCHIC
end

local function fxRect(side, slot)
  local x, y, w, h = slotRect(side, slot)
  return x + MAT_X, y + MAT_Y, w, h
end

local function movePieces(side, slot, dx, dy)
  for _, piece in ipairs(monPieces[side][slot] or {}) do
    if not piece.widget:isDestroyed() then
      piece.widget:setMarginLeft(piece.left + px(dx))
      piece.widget:setMarginTop(piece.top + px(dy))
    end
  end
end

local function runAnims()
  if animEvent then removeEvent(animEvent) end
  animEvent = nil
  local now = g_clock.millis()
  local alive = {}
  for _, anim in ipairs(anims) do
    local t = (now - anim.start) / anim.time
    if t >= 1 then
      if anim.begun and anim.finish then anim.finish(anim) end
      if anim.widget and not anim.widget:isDestroyed() then anim.widget:destroy() end
    else
      if t >= 0 then
        if not anim.begun then
          anim.begun = true
          if anim.begin then anim.widget = anim.begin() end
        end
        anim.step(t, anim.widget)
      end
      alive[#alive + 1] = anim
    end
  end
  anims = alive
  if #anims > 0 then animEvent = scheduleEvent(runAnims, 25) end
end

-- delay y time en milisegundos; begin crea el dibujo (se destruye al acabar) y step(0..1, dibujo) lo mueve
local function animate(delay, time, step, begin, finish)
  anims[#anims + 1] = { start = g_clock.millis() + delay, time = time, step = step, begin = begin, finish = finish }
end

function stopEffects()
  if animEvent then removeEvent(animEvent) animEvent = nil end
  if popupEvent then removeEvent(popupEvent) popupEvent = nil end
  anims = {}
  popupAt = 0
  if fxLayer then fxLayer:destroyChildren() end
end

-- la carta se lanza hacia el rival y vuelve
local function lunge(side, slot)
  local way = side == 1 and -1 or 1
  animate(0, 420, function(t)
    local far = t < 0.4 and (t / 0.4) ^ 2 or 1 - (t - 0.4) / 0.6
    movePieces(side, slot, 0, way * 44 * far)
  end, nil, function() movePieces(side, slot, 0, 0) end)
end

local function glow(side, slot, color, time, delay)
  local x, y, w, h = fxRect(side, slot)
  animate(delay or 0, time, function(t, widget)
    widget:setOpacity(math.sin(math.pi * t) ^ 0.6)
  end, function()
    -- images/glow.png tiene la carta en el centro (98x138 de 160x200)
    local gw, gh = w * 160 / 98, h * 200 / 138
    local widget = make('DuelImage', fxLayer, x + (w - gw) / 2, y + (h - gh) / 2, gw, gh)
    widget:setImageSource('/game_tcgduel/images/glow')
    widget:setImageColor(color)
    return widget
  end)
end

local function nameTag(side, slot, text, color)
  local x, y, w, h = fxRect(side, slot)
  local width = math.max(130, 30 + 8 * #text)
  local ty = (side == 2 and slot > 1) and y + h + 6 or y - 32
  animate(0, 1500, function(t, widget)
    widget:setOpacity(math.min(1, t * 10, (1 - t) * 5))
  end, function()
    local box = make('DuelPopup', fxLayer, x + (w - width) / 2, ty, width, 26)
    box:setPhantom(true)
    box:setBorderColor(color)
    label(box, 0, 3, width, 20, text, { font = 'poppins-semibold-13px', color = color })
    return box
  end)
end

local function burst(side, slot, name, size, delay)
  local x, y, w, h = fxRect(side, slot)
  local top = FX_COLUMN[name] and y + h - size + 8 or y + (h - size) / 2
  animate(delay, 520, function(t, widget)
    widget:setImageClip({ x = math.floor(t * FX_FRAMES) * FX_SIZE, y = 0, width = FX_SIZE, height = FX_SIZE })
    widget:setOpacity(math.min(1, (1 - t) * 4))
  end, function()
    local widget = make('DuelImage', fxLayer, x + (w - size) / 2, top, size, size)
    widget:setImageSource('/game_tcgduel/images/fx_' .. name)
    return widget
  end)
end

local function impact(hit, delay)
  local side, slot = hit.side, hit.slot
  local x, y, w, h = fxRect(side, slot)
  local strong = hit.kind == 2
  local reach = hit.kind == 0 and 2 or strong and 9 or 5
  -- si la carta ya no esta (fuera de combate o cambiada), se ensena la de antes mientras recibe el golpe
  local mon = view.mons[side][slot]
  local ghost = hit.n > 0 and (not mon or mon.n ~= hit.n)
  if ghost then
    animate(0, delay + 520, function(t, widget)
      local after = t * (delay + 520) - delay
      local dx = after > 0 and math.sin(after / 14) * reach * (1 - after / 520) or 0
      widget:setMarginLeft(px(x + dx))
      widget:setOpacity(after > 260 and 1 - (after - 260) / 260 or 1)
    end, function()
      local card = make('DuelImage', fxLayer, x, y, w, h)
      card:setImageSource(cardImage(hit.n))
      return card
    end)
  else
    animate(delay, 420, function(t)
      movePieces(side, slot, math.sin(t * 30) * reach * (1 - t), 0)
    end, nil, function() movePieces(side, slot, 0, 0) end)
  end
  animate(delay, 380, function(t, widget)
    widget:setOpacity((strong and 0.7 or 0.5) * (1 - t))
  end, function()
    local red = make('DuelBox', fxLayer, x, y, w, h)
    red:setBackgroundColor('#ff2a2a')
    return red
  end)
  if hit.kind > 0 then
    local name = effectOf(hit.by)[1]
    burst(side, slot, name, h * (strong and 1.75 or 1.35), delay)
    if strong then burst(side, slot, name, h * 1.2, delay + 140) end
  end
end

local function damageText(hit, delay, row)
  local strong = hit.kind == 2
  local x, y, w = fxRect(hit.side, hit.slot)
  animate(delay, 1300, function(t, widget)
    widget:raise() -- por encima de las llamas y demas
    widget:setMarginTop(px(y + 34 + row * 24 - 22 * math.min(1, t * 3)))
    widget:setOpacity(math.min(1, (1 - t) * 4))
  end, function()
    -- numero con sombra, para que se lea encima de cualquier efecto
    local box = make('DuelImage', fxLayer, x - 20, y + 34 + row * 24, w + 40, 36)
    local text = '-' .. hit.amount
    for _, at in ipairs({ { -2, 0 }, { 2, 0 }, { 0, -2 }, { 0, 2 } }) do
      label(box, 2 + at[1], 2 + at[2], w + 36, 32, text, { font = 'poppins-bold-26px', color = '#10151c' })
    end
    label(box, 2, 2, w + 36, 32, text, { font = 'poppins-bold-26px', color = strong and '#ffffff' or '#ffd84d' })
    return box
  end)
end

local function shadowText(x, y, w, text, color)
  local box = make('DuelImage', fxLayer, x, y, w, 36)
  for _, at in ipairs({ { -2, 0 }, { 2, 0 }, { 0, -2 }, { 0, 2 } }) do
    label(box, 2 + at[1], 2 + at[2], w - 4, 32, text, { font = 'poppins-bold-26px', color = '#10151c' })
  end
  label(box, 2, 2, w - 4, 32, text, { font = 'poppins-bold-26px', color = color })
  return box
end

-- monedas de una jugada: late 0 las de antes del golpe, 1 las de acabar el turno. Devuelve lo que tardan en caer
local COIN = 76

function tossCoins(new, late, delay)
  local list = {}
  for _, show in ipairs(new.shows) do
    if show.kind == 'coin' and show.slot == late and #list < 8 then list[#list + 1] = show.n == 1 end
  end
  if #list == 0 then return 0 end
  local step = COIN + 14
  local left = MAT_X + 470 - (step * #list - 14) / 2
  local top = MAT_Y + 295 - COIN / 2
  for i, heads in ipairs(list) do
    local cx = left + step * (i - 1) + COIN / 2
    local start = delay + (i - 1) * 110
    local face
    animate(start, 1150, function(t, widget)
      widget:raise()
      -- gira y sube la primera mitad; luego se queda con el resultado
      local fly = math.min(1, t / 0.5)
      local turn = math.cos(fly * math.pi * 6)
      local width = math.max(6, COIN * math.abs(turn))
      local now = (turn >= 0) == heads
      if now ~= face then
        face = now
        widget:setImageSource('/game_tcgduel/images/coin_' .. (now and 'heads' or 'tails'))
      end
      place(widget, cx - width / 2, top - 70 * math.sin(math.pi * fly), width, COIN)
      widget:setOpacity(math.min(1, (1 - t) * 6))
    end, function() return make('DuelImage', fxLayer, cx - COIN / 2, top, COIN, COIN) end)
    if #list <= 3 then
      animate(start + 575, 575, function(t, widget)
        widget:raise()
        widget:setOpacity(math.min(1, (1 - t) * 3))
      end, function()
        return shadowText(cx - 60, top + COIN - 4, 120, heads and tr('Heads') or tr('Tails'), heads and '#ffd84d' or '#d5deea')
      end)
    end
  end
  return 800 + (#list - 1) * 110
end

-- la carta de antes se vuelve blanca y aparece la nueva
local function evolveFlash(show, delay)
  local x, y, w, h = fxRect(show.side, show.slot)
  local old = tonumber(show.extra) or 0
  if old > 0 then
    animate(0, delay + 330, function() end, function()
      local card = make('DuelImage', fxLayer, x, y, w, h)
      card:setImageSource(cardImage(old))
      return card
    end)
  end
  animate(delay, 900, function(t, widget)
    widget:raise()
    widget:setOpacity(t < 0.35 and t / 0.35 or ((1 - t) / 0.65) ^ 1.5)
  end, function()
    local white = make('DuelBox', fxLayer, x, y, w, h)
    white:setBackgroundColor('#ffffff')
    return white
  end)
  glow(show.side, show.slot, effectOf(show.n)[2], 950, delay)
end

local function condPulse(show, delay)
  local color = CONDITIONS[show.extra] or '#ffffff'
  local x, y, w, h = fxRect(show.side, show.slot)
  glow(show.side, show.slot, color, 800, delay)
  animate(delay, 600, function(t, widget)
    widget:setOpacity(0.6 * math.sin(math.pi * t))
  end, function()
    local wash = make('DuelBox', fxLayer, x, y, w, h)
    wash:setBackgroundColor(color)
    return wash
  end)
end

-- el premio va de su montoncito a la mano; el propio se da la vuelta por el camino
local function prizeFly(show, delay)
  local x, y = 26, 486 - 92 * (show.slot - 1)
  local tx, ty = 438, 650
  if show.side == 2 then x, y, tx, ty = 850, 18 + 92 * (show.slot - 1), 130, 60 end
  local open = false
  animate(0, delay + 650, function(t, widget)
    local go = math.max(0, (t * (delay + 650) - delay) / 650)
    widget:raise()
    local ease = go * go * (3 - 2 * go)
    local size = show.side == 1 and 1 + 0.5 * ease or 1 - 0.4 * ease
    local flip = show.n > 0 and math.abs(math.cos(math.pi * math.min(1, go * 1.4))) or 1
    if show.n > 0 and not open and go * 1.4 > 0.5 then
      open = true
      widget:setImageSource(cardImage(show.n))
    end
    local w, h = 64 * size, 86 * size
    local cx, cy = MAT_X + x + 32 + (tx - x) * ease, MAT_Y + y + 43 + (ty - y) * ease - 60 * math.sin(math.pi * ease)
    local wide = math.max(4, w * flip)
    place(widget, cx - wide / 2, cy - h / 2, wide, h)
    widget:setOpacity(math.min(1, (1 - go) * 5))
  end, function()
    local card = make('DuelImage', fxLayer, MAT_X + x, MAT_Y + y, 64, 86)
    card:setImageSource('/game_tcgcards/images/back')
    return card
  end)
end

local function koText(show, delay)
  local x, y, w, h = fxRect(show.side, show.slot)
  animate(delay, 800, function(t, widget)
    widget:raise()
    widget:setOpacity(math.min(1, t * 8, (1 - t) * 4))
  end, function() return shadowText(x - 20, y + h / 2 - 4, w + 40, 'K.O.', '#ff5a4d') end)
end

-- se llama antes de dibujar la jugada (para que las preguntas esperen); runAnims la arranca despues.
-- Orden: ataque o habilidad, golpes, estados, veneno y demas, monedas de acabar el turno, KO y premios.
function playEffects()
  if #view.shows == 0 and #view.hits == 0 then return end
  local by = { attack = {}, ability = {}, evolve = {}, cond = {}, ko = {}, prize = {}, coin = {} }
  for _, show in ipairs(view.shows) do
    if by[show.kind] then table.insert(by[show.kind], show) end
  end
  local last = 0
  for _, show in ipairs(by.attack) do
    local mon = view.mons[show.side][show.slot]
    if mon and mon.n == show.n then lunge(show.side, show.slot) end
    last = 420
  end
  for _, show in ipairs(by.ability) do
    local card = cards()[show.n] or {}
    local ability = card.abilities and card.abilities[1] or {}
    local color = effectOf(show.n)[2]
    glow(show.side, show.slot, color, 900)
    nameTag(show.side, show.slot, ability.name or '', color)
    last = 800
  end
  for _, show in ipairs(by.evolve) do
    evolveFlash(show, 0)
    last = math.max(last, 900)
  end
  local rows = {}
  local function strike(hit, delay)
    local key = hit.side * 10 + hit.slot
    impact(hit, delay)
    damageText(hit, delay + 60, rows[key] or 0)
    rows[key] = ((rows[key] or 0) + 1) % 3
    last = math.max(last, delay + 650)
  end
  local strikes, others = {}, {}
  for _, hit in ipairs(view.hits) do table.insert(hit.kind > 0 and strikes or others, hit) end
  for i, hit in ipairs(strikes) do strike(hit, (#by.attack > 0 and 150 or 0) + (i - 1) * 90) end
  -- estados: si el ataque no hizo dano, el efecto de su tipo sale con el estado
  local attack = by.attack[1]
  local condAt = #strikes > 0 and 330 + #strikes * 90 or #view.shows > #by.cond and 200 or 0
  for i, show in ipairs(by.cond) do
    local mon = view.mons[show.side][show.slot]
    if mon and mon.n == show.n then
      condPulse(show, condAt + (i - 1) * 120)
      if attack and #strikes == 0 and show.side ~= attack.side then
        local _, _, _, h = fxRect(show.side, show.slot)
        burst(show.side, show.slot, effectOf(attack.n)[1], h * 1.35, 150)
      end
      last = math.max(last, condAt + 600)
    end
  end
  local otherAt = (#strikes > 0 or #by.cond > 0) and last - 50 or #view.shows > 0 and 350 or 0
  for i, hit in ipairs(others) do strike(hit, otherAt + (i - 1) * 150) end
  last = math.max(last, last + tossCoins(view, 1, math.max(0, last - 200)) - 200)
  local koAt = math.max(0, last - 250)
  for i, show in ipairs(by.ko) do
    koText(show, koAt)
    last = math.max(last, koAt + 700)
  end
  for i, show in ipairs(by.prize) do
    prizeFly(show, (#by.ko > 0 and koAt + 250 or last) + (i - 1) * 180)
  end
  if #by.prize > 0 then last = math.max(last, (#by.ko > 0 and koAt + 250 or last) + 650 + (#by.prize - 1) * 180) end
  popupAt = g_clock.millis() + last
end

-- ===================== Dibujar todo =====================
local function updateClock()
  if clockLabel and not clockLabel:isDestroyed() and view then
    local left = math.max(0, math.ceil((deadline - g_clock.millis()) / 1000))
    clockLabel:setText(view.over and '' or string.format('%d:%02d', math.floor(left / 60), left % 60))
    clockLabel:setColor(left <= 10 and view.waiting and '#ff9d94' or '#ffffff')
  end
  if window and view and not view.over then
    clockEvent = scheduleEvent(updateClock, 500)
  end
end

local function drawTop()
  local top = make('DuelBox', board, 0, 0, W, 50)
  top:setBackgroundColor('#202a36')
  local title = tr('Card duel')
  if view.ranked then
    title = tr('Ranked') .. ' - ' .. tr('you %d, rival %d', view.ranked.mine, view.ranked.rival) .. (view.ranked.counts and '' or ' (' .. tr('test match, no points') .. ')')
  end
  if view.title then title = tr('Tournament') .. ' - ' .. view.title end
  label(board, 18, 14, 700, 24, title, { font = 'poppins-bold-16px', align = AlignLeftCenter })
  local status = view.over and '' or view.watch and tr("%s's turn", view.sides[view.myTurn and 1 or 2].name or '') or view.waiting and (view.myTurn and tr('Your turn') or tr('Choose')) or tr("%s's turn", view.sides[2].name or '')
  label(board, 780, 14, 240, 24, status, { font = 'poppins-semibold-13px', align = AlignRightCenter, color = view.waiting and '#f2c14e' or '#8cc4f5' })
  clockLabel = label(board, 1030, 14, 60, 24, '', { font = 'poppins-bold-16px' })
  if not view.over then
    local give = make('DuelButton', board, 1100, 10, 84, 30)
    give:setBackgroundColor('#202a36')
    give.onClick = view.watch and function() hide() end or askSurrender
    label(give, 0, 6, 84, 18, view.watch and tr('Leave') or tr('Surrender'), { color = '#ff9d94' })
  end
  if view.watch then return end
  local min = make('DuelButton', board, 1194, 10, 32, 30)
  min:setBackgroundColor('#202a36')
  min:setTooltip(tr('Hide (the duel goes on)'))
  min.onClick = function() hide() end
  label(min, 0, 4, 32, 20, '_', { font = 'poppins-semibold-13px' })
end

function render()
  if not window or not view then return end
  board:destroyChildren()
  monPieces[1], monPieces[2] = {}, {}
  local mat = make('DuelImage', board, MAT_X, MAT_Y, 940, 590)
  mat:setImageSource('/game_tcgduel/images/mat')
  local handBox = make('DuelBox', board, 0, 640, 940, 178)
  handBox:setBackgroundColor('#111820')
  drawTop()
  if view.stadium > 0 then
    local card = make('DuelCard', board, MAT_X + 690, MAT_Y + 243, 76, 104)
    card:setImageSource(cardImage(view.stadium))
    previewOnHover(card, view.stadium)
  end
  drawSide(2)
  drawSide(1)
  drawHand()
  drawPanel()
  drawPopup()
end

-- la ventana se encoge si no cabe en la pantalla
function fitWindow(widget, w, h)
  local screen = rootWidget:getSize()
  scale = math.min(1, (screen.width - 16) / w, (screen.height - 16) / h)
  widget:setSize({ width = px(w), height = px(h) })
end

-- dibuja algo que no se encoge con la ventana del duelo
local function atFullSize(callback)
  local old = scale
  scale = 1
  callback()
  scale = old
end

-- para tcgbet.lua y tcgqueue.lua
ui = { atFullSize = atFullSize, say = say, cards = cards, cardImage = cardImage, make = make, place = place, label = label, button = button, split = split }

-- ===================== Mostrar y esconder =====================
function show()
  if not view then return end
  if returnButton then returnButton:destroy() returnButton = nil end
  fitWindow(window, W, H)
  window:show()
  window:raise()
  window:focus()
  render()
end

-- el proximo duelo que se mire se ensena aunque sea el mismo que se dejo
function forgetLeftDuel()
  leftDuel = nil
end

function hide()
  -- escondida no se anima: se queda con lo ultimo recibido
  if #queue > 0 then view, deadline = queue[#queue], queue[#queue].deadline end
  clearQueue()
  stopEffects()
  window:hide()
  if view and view.watch then
    if not view.over and g_game.isOnline() then
      leftDuel = view.id
      say('torneo dejar')
    end
    view = nil
  end
  if returnButton then returnButton:destroy() returnButton = nil end
  if view and not view.over then
    returnButton = g_ui.createWidget('DuelReturnButton', rootWidget)
    returnButton:setText(tr('Back to the duel'))
    returnButton.onClick = show
  else
    view = nil
  end
end

function askSurrender()
  local box
  local function no() box:destroy() end
  local function yes() box:destroy() say('rendirse') end
  box = displayGeneralBox(tr('Card duel'), tr('Do you want to surrender?'),
    { { text = tr('Yes'), callback = yes }, { text = tr('No'), callback = no }, anchor = AnchorHorizontalCenter }, yes, no)
end

local function closeInvite()
  if inviteEvent then removeEvent(inviteEvent) inviteEvent = nil end
  if inviteWindow then inviteWindow:destroy() inviteWindow = nil end
end

local function showInvite(name, seconds, trade)
  closeInvite()
  local old = scale
  scale = 1
  inviteWindow = g_ui.createWidget('DuelPopup', rootWidget)
  inviteWindow:setSize({ width = 330, height = 128 })
  inviteWindow:addAnchor(AnchorTop, 'parent', AnchorTop)
  inviteWindow:addAnchor(AnchorHorizontalCenter, 'parent', AnchorHorizontalCenter)
  inviteWindow:setMarginTop(110)
  label(inviteWindow, 10, 14, 310, 44, trade and tr('%s wants to trade with you', name) or tr('%s challenges you to a card duel', name), { font = 'poppins-semibold-13px', wrap = true })
  local yes = button(inviteWindow, 24, 76, 134, 36, true, function() closeInvite() say('aceptar ' .. name) end)
  label(yes, 0, 8, 134, 20, tr('Accept'), { font = 'poppins-semibold-13px', color = '#221a02' })
  local no = button(inviteWindow, 172, 76, 134, 36, false)
  no.onClick = function() closeInvite() say('rechazar ' .. name) end
  label(no, 0, 8, 134, 20, tr('Reject'), { font = 'poppins-semibold-13px' })
  scale = old
  inviteEvent = scheduleEvent(closeInvite, seconds * 1000)
end

-- pone en el tapete una jugada recibida
function applyView(new)
  local before = view
  local fresh = not before or before.over ~= nil or before.id ~= new.id
  view = new
  deadline = new.deadline
  -- si la carta elegida ya no esta en su sitio, se suelta
  if selected and (fresh or not before.hand[selected] or not view.hand[selected] or before.hand[selected].n ~= view.hand[selected].n or view.ask or not view.myTurn) then
    selected = nil
  end
  closeInvite()
  if fresh then stopEffects() end
  if window:isVisible() then playEffects() end
  if fresh or view.over then
    show()
  elseif window:isVisible() then
    render()
  end
  runAnims()
  if clockEvent then removeEvent(clockEvent) end
  updateClock()
end

function clearQueue()
  if queueEvent then removeEvent(queueEvent) queueEvent = nil end
  queue, tossed = {}, nil
end

-- ensena la siguiente jugada de la cola cuando ha acabado la anterior (popupAt)
function nextView()
  if queueEvent then removeEvent(queueEvent) queueEvent = nil end
  -- si no se ve la ventana o se acumulan muchas, se salta a la ultima (cada una trae el tapete entero)
  if not window:isVisible() or #queue > 6 then queue = { queue[#queue] } end
  while #queue > 0 do
    local new = queue[1]
    local same = view and not view.over and view.id == new.id and window:isVisible()
    local wait = same and popupAt - g_clock.millis() or 0
    if wait <= 0 and same and tossed ~= new then
      -- con monedas antes de la jugada, el tapete espera a que caigan para no adelantar el resultado
      tossed = new
      wait = tossCoins(new, 0, 0)
      if wait > 0 then
        popupAt = g_clock.millis() + wait
        runAnims()
      end
    end
    if wait > 0 then
      queueEvent = scheduleEvent(nextView, wait)
      return
    end
    table.remove(queue, 1)
    applyView(new)
  end
end

function onDuelOpcode(protocol, opcode, buffer)
  local kind = buffer:match('^(%a+)')
  if onBetMessage(kind, buffer) or onQueueMessage(kind, buffer) or onTourMessage(kind, buffer) then return end
  if kind == 'invite' then
    local p = split(buffer)
    showInvite(p[2], tonumber(p[3]) or 30, p[4] == '1')
  elseif kind == 'state' then
    if leftDuel and buffer:find('\nwatch|', 1, true) and buffer:match('^state|(%d+)') == tostring(leftDuel) then return end
    local new = parse(buffer)
    new.deadline = g_clock.millis() + new.seconds * 1000
    queue[#queue + 1] = new
    nextView()
  elseif kind == 'none' then
    view = nil
    clearQueue()
    hide()
  end
end

-- ===================== Clic derecho sobre un entrenador =====================
local function canChallenge(menuPosition, lookThing, useThing, creatureThing)
  return creatureThing ~= nil and creatureThing:isPlayer() and not creatureThing:isLocalPlayer()
end

local function challenge(menuPosition, lookThing, useThing, creatureThing)
  say('retar ' .. creatureThing:getName())
end

local function trade(menuPosition, lookThing, useThing, creatureThing)
  say('cambio ' .. creatureThing:getName())
end

-- desde la ventana de cartas (modules/game_tcgcards)
function practice()
  if view and not view.over then return show() end
  say('practicar')
end

function onGameEnd()
  closeInvite()
  closeBet()
  closeQueue()
  closeTour()
  view = nil
  clearQueue()
  selected = nil
  hide()
end

function init()
  window = g_ui.displayUI('tcgduel')
  window:hide()
  board = make('DuelBox', window, 0, 0, W, H)
  board:setBackgroundColor('#00000000')
  panel = make('DuelBox', window, 0, 0, W, H)
  panel:setBackgroundColor('#00000000')
  -- ocupan toda la ventana, tambien cuando se encoge
  fxLayer = make('DuelBox', window, 0, 0, W, H)
  fxLayer:setBackgroundColor('#00000000')
  for _, layer in ipairs({ board, panel, fxLayer }) do
    layer:breakAnchors()
    layer:fill('parent')
  end
  ProtocolGame.registerExtendedOpcode(OPCODE, onDuelOpcode)
  connect(g_game, { onGameEnd = onGameEnd })
  modules.game_interface.addMenuHook('tcgduel', tr('Challenge to a card duel'), challenge, canChallenge)
  modules.game_interface.addMenuHook('tcgduel', tr('Trade cards'), trade, canChallenge)
end

function terminate()
  closeBet()
  closeQueue()
  closeTour()
  ProtocolGame.unregisterExtendedOpcode(OPCODE)
  disconnect(g_game, { onGameEnd = onGameEnd })
  modules.game_interface.removeMenuHook('tcgduel', tr('Challenge to a card duel'))
  modules.game_interface.removeMenuHook('tcgduel', tr('Trade cards'))
  if clockEvent then removeEvent(clockEvent) clockEvent = nil end
  closeInvite()
  clearQueue()
  stopEffects()
  if returnButton then returnButton:destroy() returnButton = nil end
  window:destroy()
  window = nil
end
