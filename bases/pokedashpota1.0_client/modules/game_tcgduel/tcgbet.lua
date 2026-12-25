-- Mesa de apuestas de los duelos de cartas: cada uno pone Pokemon, cartas y dinero, y los dos validan.
-- El servidor manda siempre como esta la mesa (data/lib/core/tcgbets.lua); aqui solo se dibuja y se envian ordenes.
--
--   bet|rival|version|yo validado|rival validado|segundos|banco|segundos de revision|1 si es un intercambio (sin duelo)
--   bmoney|lado|cantidad      bpoke|lado|posicion|nombre|icono|ficha      bcard|lado|carta|copias
--   bpicks|1 empieza la lista, 0 sigue      bpick|n|nombre|icono|ficha      bfree|carta:copias,...      betend
-- Lado: 1 yo, 2 rival. La ficha trae sus lineas separadas por ";".

local W, H = 1000, 560
local COLUMN = 500

local betWindow, layer, picker, moneyEdit
local bet = nil
local picks, free = {}, {}
local pickerKind, pickerPage = nil, 1
local deadline, reviewUntil = 0, 0
local clock, validateButton, validateLabel, timerEvent

local function send(text)
  ui.say('apuesta ' .. text)
end

local function sheet(info)
  return ((info or ''):gsub(';', '\n'))
end

-- ===================== Leer =====================
local function readBet(buffer)
  local b = { money = { 0, 0 }, pokes = { {}, {} }, cards = { {}, {} } }
  for line in (buffer .. '\n'):gmatch('(.-)\n') do
    local p = ui.split(line)
    local side = tonumber(p[2])
    if p[1] == 'bet' then
      b.rival, b.version, b.ok = p[2], tonumber(p[3]), { p[4] == '1', p[5] == '1' }
      b.seconds, b.bank, b.review = tonumber(p[6]) or 0, tonumber(p[7]) or 0, tonumber(p[8]) or 0
      b.trade = p[9] == '1'
    elseif p[1] == 'bmoney' then
      b.money[side] = tonumber(p[3]) or 0
    elseif p[1] == 'bpoke' then
      table.insert(b.pokes[side], { index = tonumber(p[3]), name = p[4], icon = p[5], info = p[6] or '' })
    elseif p[1] == 'bcard' then
      table.insert(b.cards[side], { n = tonumber(p[3]), count = tonumber(p[4]) or 1 })
    end
  end
  return b
end

-- ===================== Dibujar =====================
local function smallButton(parent, x, y, w, text, callback)
  local widget = ui.make('DuelButton', parent, x, y, w, 28)
  widget.onClick = callback
  ui.label(widget, 0, 5, w, 18, text)
  return widget
end

local function drawColumn(side)
  local x = (side - 1) * COLUMN + 24
  local mine = side == 1
  local color = mine and '#f2c14e' or '#8cc4f5'
  ui.label(layer, x, 62, 300, 26, bet.trade and (mine and tr('You give') or tr('%s gives', bet.rival)) or mine and tr('You bet') or tr('%s bets', bet.rival), { font = 'poppins-bold-16px', color = color, align = AlignLeftCenter })
  local pill = ui.make('DuelBox', layer, x + 332, 63, 120, 24)
  pill:setBackgroundColor(bet.ok[side] and '#1f6b3a' or '#3a404b')
  ui.label(layer, x + 332, 63, 120, 24, bet.ok[side] and tr('Validated') or tr('Not validated'))

  -- Pokemon: 2 columnas x 3
  ui.label(layer, x, 98, 200, 28, tr('Pokemon'), { font = 'poppins-semibold-13px', align = AlignLeftCenter })
  if mine then smallButton(layer, x + 312, 98, 140, tr('Add Pokemon'), function() send('lista') end) end
  for i = 1, 6 do
    local poke = bet.pokes[side][i]
    local bx, by = x + ((i - 1) % 2) * 229, 132 + math.floor((i - 1) / 2) * 50
    local box = ui.make(poke and mine and 'DuelButton' or 'DuelBox', layer, bx, by, 223, 44)
    box:setPhantom(false)
    if poke then
      local icon = pokemonIcon(poke.icon)
      if icon then ui.make('DuelImage', box, 4, 4, 36, 36):setImageSource(icon) end
      ui.label(box, 46, 4, 172, 20, poke.name, { font = 'poppins-semibold-13px', align = AlignLeftCenter })
      -- la primera linea util de la ficha: tipo, nivel y vida se ven enteros al pasar el raton
      ui.label(box, 46, 23, 172, 17, (poke.info:match('^[^;]*;[^;]*;([^;]*)') or ''), { color = '#b4c3d1', align = AlignLeftCenter })
      box:setTooltip(sheet(poke.info) .. (mine and '\n\n' .. tr('Click: take it back') or ''))
      if mine then box.onClick = function() send('quitar ' .. poke.index) end end
    end
  end

  -- cartas: 8 distintas
  ui.label(layer, x, 288, 200, 28, tr('Cards'), { font = 'poppins-semibold-13px', align = AlignLeftCenter })
  if mine then smallButton(layer, x + 312, 288, 140, tr('Add cards'), function() send('cartas') end) end
  for i = 1, 8 do
    local card = bet.cards[side][i]
    local bx = x + (i - 1) * 57
    local box = ui.make(card and mine and 'DuelButton' or 'DuelBox', layer, bx, 322, 53, 74)
    box:setPhantom(false)
    if card then
      local data = ui.cards()[card.n] or {}
      ui.make('DuelImage', box, 1, 1, 51, 72):setImageSource(ui.cardImage(card.n))
      ui.make('DuelBox', box, 27, 55, 25, 18)
      ui.label(box, 27, 55, 25, 18, 'x' .. card.count)
      box:setTooltip(card.count .. 'x ' .. (data.name or '?') .. ' (' .. (data.rarity or '') .. ')' .. (mine and '\n\n' .. tr('Click: take one back') or ''))
      if mine then box.onClick = function() send('carta ' .. card.n .. ' ' .. (card.count - 1)) end end
    end
  end

  -- dinero
  ui.label(layer, x, 410, 90, 28, tr('Money'), { font = 'poppins-semibold-13px', align = AlignLeftCenter })
  ui.label(layer, x + 90, 410, 220, 28, money(bet.money[side]), { font = 'poppins-bold-16px', color = bet.money[side] > 0 and color or '#b4c3d1', align = AlignLeftCenter })
  if mine then
    ui.label(layer, x, 442, 214, 28, tr('Bank: %s', money(bet.bank)), { color = '#b4c3d1', align = AlignLeftCenter })
    smallButton(layer, x + 352, 442, 100, tr('Set'), function()
      local amount = tonumber((moneyEdit:getText():gsub('%D', '')))
      send('dinero ' .. string.format('%d', amount or 0))
    end)
  end
end

local function drawBottom()
  local empty = true
  for side = 1, 2 do
    empty = empty and bet.money[side] == 0 and #bet.pokes[side] == 0 and #bet.cards[side] == 0
  end
  local text
  if bet.ok[1] then
    text = tr('Waiting for %s to validate.', bet.rival)
  elseif bet.ok[2] then
    text = tr('%s has validated. Check both sides and validate.', bet.rival)
  elseif empty and bet.trade then
    text = tr('Put in what you want to trade. It can also be a gift.')
  elseif bet.trade then
    text = tr('When you both validate, each gets what the other gives. Any change clears it.')
  elseif empty then
    text = tr('No bets: if you both validate, it is a normal friendly duel.')
  else
    text = tr('The winner takes everything. Any change clears both validations.')
  end
  ui.label(layer, 24, 500, 600, 36, text, { font = 'poppins-semibold-13px', align = AlignLeftCenter })
  local cancel = ui.make('DuelButton', layer, 650, 500, 120, 38)
  cancel.onClick = function() send('cancelar') end
  ui.label(cancel, 0, 9, 120, 20, tr('Cancel'), { font = 'poppins-semibold-13px' })
  validateButton = ui.make('DuelButton', layer, 782, 500, 194, 38)
  validateLabel = ui.label(validateButton, 0, 9, 194, 20, '', { font = 'poppins-semibold-13px' })
end

-- reloj de la mesa y espera de revision (el servidor tambien la exige)
local function updateTimer()
  if timerEvent then removeEvent(timerEvent) timerEvent = nil end
  if not bet or not betWindow then return end
  local now = g_clock.millis()
  local left = math.max(0, math.ceil((deadline - now) / 1000))
  clock:setText(string.format('%d:%02d', math.floor(left / 60), left % 60))
  local review = math.ceil((reviewUntil - now) / 1000)
  local ready = review <= 0
  validateButton:setBackgroundColor(not ready and '#2a3542' or bet.ok[1] and '#3a6fd0' or '#f2c14e')
  validateLabel:setColor(ready and not bet.ok[1] and '#221a02' or '#ffffff')
  validateLabel:setText(not ready and tr('Something changed: check it (%d)', review) or bet.ok[1] and tr('Remove validation') or bet.trade and tr('Validate trade') or tr('Validate bet'))
  local version = bet.version
  validateButton.onClick = ready and function() send('validar ' .. version) end or nil
  timerEvent = scheduleEvent(updateTimer, 250)
end

-- ===================== Elegir Pokemon o cartas =====================
local function closePicker()
  if picker then picker:destroy() picker = nil end
  pickerKind = nil
end

local function cardsLeft()
  local used = {}
  for _, card in ipairs(bet.cards[1]) do used[card.n] = card.count end
  local list = {}
  for _, entry in ipairs(free) do
    local left = entry.count - (used[entry.n] or 0)
    if left > 0 then list[#list + 1] = { n = entry.n, left = left, used = used[entry.n] or 0 } end
  end
  return list
end

function drawPicker()
  if picker then picker:destroy() picker = nil end
  if not pickerKind or not bet then return end
  picker = ui.make('DuelPopup', betWindow, 90, 56, 820, 440)
  local isCards = pickerKind == 'cards'
  ui.label(picker, 20, 12, 500, 26, isCards and tr('Choose cards') or tr('Choose a Pokemon'), { font = 'poppins-bold-16px', align = AlignLeftCenter })
  smallButton(picker, 700, 12, 100, tr('Done'), function() addEvent(closePicker) end)
  local list = isCards and cardsLeft() or picks
  local perPage = isCards and 20 or 18
  local pages = math.max(1, math.ceil(#list / perPage))
  pickerPage = math.max(1, math.min(pickerPage, pages))
  if #list == 0 then
    ui.label(picker, 40, 180, 740, 40, isCards and tr('You have no spare cards: the copies in your decks don\'t count.')
      or tr('You have no Pokemon to put in. Your starter and the one in use don\'t count.'), { font = 'poppins-semibold-13px', wrap = true })
  end
  for i = 1, perPage do
    local index = (pickerPage - 1) * perPage + i
    local entry = list[index]
    if entry and isCards then
      local x, y = 20 + ((i - 1) % 10) * 78, 52 + math.floor((i - 1) / 10) * 168
      local data = ui.cards()[entry.n] or {}
      local card = ui.make('DuelCard', picker, x, y, 74, 104)
      card:setImageSource(ui.cardImage(entry.n))
      card:setTooltip((data.name or '?') .. ' (' .. (data.rarity or '') .. ')')
      card.onClick = function() send('carta ' .. entry.n .. ' ' .. (entry.used + 1)) end
      ui.label(picker, x - 2, y + 107, 78, 16, data.name or '?')
      ui.label(picker, x - 2, y + 123, 78, 16, tr('Free: %d', entry.left), { color = '#b4c3d1' })
    elseif entry then
      local x, y = 20 + ((i - 1) % 3) * 262, 52 + math.floor((i - 1) / 3) * 54
      local row = ui.make('DuelButton', picker, x, y, 256, 48)
      local icon = pokemonIcon(entry.icon)
      if icon then ui.make('DuelImage', row, 6, 6, 36, 36):setImageSource(icon) end
      ui.label(row, 50, 5, 200, 20, entry.name, { font = 'poppins-semibold-13px', align = AlignLeftCenter })
      ui.label(row, 50, 25, 200, 17, (entry.info:match('^[^;]*;[^;]*;([^;]*)') or ''), { color = '#b4c3d1', align = AlignLeftCenter })
      row:setTooltip(sheet(entry.info))
      row.onClick = function() send('poke ' .. entry.index) end
    end
  end
  if pages > 1 then
    smallButton(picker, 280, 398, 80, '<', function() pickerPage = pickerPage - 1 addEvent(drawPicker) end)
    ui.label(picker, 360, 398, 100, 28, pickerPage .. ' / ' .. pages)
    smallButton(picker, 460, 398, 80, '>', function() pickerPage = pickerPage + 1 addEvent(drawPicker) end)
  end
end

-- ===================== Mostrar =====================
local function renderBet()
  layer:destroyChildren()
  local top = ui.make('DuelBox', layer, 0, 0, W, 50)
  top:setBackgroundColor('#202a36')
  ui.label(layer, 24, 12, 700, 26, bet.trade and tr('Trade with %s', bet.rival) or tr('Duel bet against %s', bet.rival), { font = 'poppins-bold-16px', align = AlignLeftCenter })
  clock = ui.label(layer, 896, 12, 80, 26, '', { font = 'poppins-bold-16px', align = AlignRightCenter })
  local line = ui.make('DuelBox', layer, COLUMN - 1, 50, 2, 432)
  line:setBackgroundColor('#3a4756')
  local foot = ui.make('DuelBox', layer, 0, 482, W, 2)
  foot:setBackgroundColor('#3a4756')
  drawColumn(1)
  drawColumn(2)
  drawBottom()
  updateTimer()
  drawPicker()
end

local function openBet()
  betWindow = g_ui.createWidget('DuelBetWindow', rootWidget)
  fitWindow(betWindow, W, H)
  layer = ui.make('DuelBox', betWindow, 0, 0, W, H)
  layer:setBackgroundColor('#00000000')
  layer:breakAnchors()
  layer:fill('parent')
  -- fuera de la capa que se redibuja: asi no se borra lo que se esta escribiendo
  moneyEdit = ui.make('DuelEdit', betWindow, 24 + 224, 442, 122, 28)
  betWindow:raise()
  betWindow:focus()
end

function closeBet()
  if timerEvent then removeEvent(timerEvent) timerEvent = nil end
  bet = nil
  picks, free = {}, {}
  pickerKind, picker, pickerPage = nil, nil, 1
  if betWindow then
    betWindow:destroy()
    betWindow = nil
  end
end

-- devuelve true si el mensaje era de la mesa de apuestas
function onBetMessage(kind, buffer)
  if kind == 'bet' then
    bet = readBet(buffer)
    deadline = g_clock.millis() + bet.seconds * 1000
    reviewUntil = g_clock.millis() + bet.review * 1000
    if not betWindow then openBet() end
    fitWindow(betWindow, W, H)
    renderBet()
  elseif kind == 'betend' then
    closeBet()
  elseif kind == 'bpicks' then
    if not bet then return true end
    if buffer:match('^bpicks|1') then picks = {} end
    for line in (buffer .. '\n'):gmatch('(.-)\n') do
      local p = ui.split(line)
      if p[1] == 'bpick' then
        picks[#picks + 1] = { index = tonumber(p[2]), name = p[3], icon = p[4], info = p[5] or '' }
      end
    end
    if pickerKind ~= 'pokes' then pickerPage = 1 end
    pickerKind = 'pokes'
    drawPicker()
  elseif kind == 'bfree' then
    if not bet then return true end
    free = {}
    for n, count in buffer:gmatch('(%d+):(%d+)') do
      free[#free + 1] = { n = tonumber(n), count = tonumber(count) }
    end
    table.sort(free, function(a, b) return a.n < b.n end)
    pickerKind, pickerPage = 'cards', 1
    drawPicker()
  else
    return false
  end
  return true
end
