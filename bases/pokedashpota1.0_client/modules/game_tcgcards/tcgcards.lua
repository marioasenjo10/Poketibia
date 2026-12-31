-- Album de cartas TCG (coleccion 151 de TCGdex).
-- Datos de las cartas: cards_data.lua (generado con tools/tcgdex/descargar-cartas.ps1).
-- Imagenes: cards/low/NNN.png (album) y cards/high/NNN.png (carta en grande).
-- El servidor manda por el opcode 97 que cartas tiene el jugador (data/lib/core/tcgcards.lua):
--   all|n:c:b,...     todo el album (carta : copias : ligadas)      set|n|c|b   una carta cambia
--   packs|c           sobres sin abrir      opened|quedan|carta:nueva:rareza,...   lo que ha salido (tcgpacks.lua)
--   reveal|n|titulo|texto   escena de una carta especial (cardreveal.lua)
--   open              abrir la ventana (el jugador ha usado su archivador de cartas)
--   decks|activa|max  las barajas, una por linea (data/lib/core/tcgdecks.lua): id~nombre~n,n,n~prestada~problema
--   ranked|...        las clasificatorias: mi Elo, los 10 mejores y mis ultimas partidas (data/lib/core/tcgranked.lua)
-- Se abre usando el archivador (casilla CARTAS de la barra de abajo) o con el boton de la barra de arriba.
-- El cliente pide el album con "tcgalbum abrir".

local OPCODE_TCG = 97
local COLUMNS, ROWS = 6, 3
local PER_PAGE = COLUMNS * ROWS

local RARITY_COLORS = {
  common = '#9aa4b2', uncommon = '#43a047', rare = '#1e88e5', double = '#f2c14e', special = '#e040fb', other = '#9aa4b2',
}

window = nil
cardsButton = nil

local owned = {}         -- numero de carta -> copias
local bound = {}         -- numero de carta -> copias ligadas (no se venden)
local numbers = {}       -- todos los numeros de carta, ordenados
local filtered = {}
local filter = 'all'     -- all | mine | missing
local page = 1
local selected = nil
local cells = {}

-- barajas
local DECK_SIZE = 20
local deckMode = false
local decks = {}         -- las del servidor: { id, name, cards, loan, problem }
local activeDeck = 101
local maxDecks = 6
local deckIndex = 1      -- la que se ve; #decks + 1 es una nueva
local editing = nil      -- copia que se edita: { id, name, cards, loan, problem, changed }

-- clasificatorias
local rankedMode = false
local ranked = nil       -- lo ultimo que ha mandado el servidor
-- sobres
local packsMode = false
local packs = 0
local reveal = nil       -- cartas del ultimo sobre: { {n, new, rarity, shown}, ... }
local revealEvents = {}
local waitingPack = false

local queueState = 0     -- 0 fuera, 1 buscando, 2 en pausa
local rankedMessage = nil -- por que no se ha podido buscar

local function child(id)
  return window:recursiveGetChildById(id)
end

local function rarityKey(rarity)
  -- sin tildes: 'Rara Hiper' llega en latin-1
  local r = (rarity or ''):lower():gsub('[\128-\255]', '')
  if r:find('doble') or r:find('double') then return 'double' end
  if r:find('ilustr') or r:find('illustr') or r:find('hiper') or r:find('hper') or r:find('ultra') or r:find('secret') or r:find('hyper') or r:find('special') or r:find('especial') then return 'special' end
  if r:find('poco') or r:find('uncommon') or r:find('infrecuente') then return 'uncommon' end
  if r:find('com') then return 'common' end
  if r:find('rar') then return 'rare' end
  return 'other'
end

-- high es opcional (descargar-cartas.ps1 -Grandes); si no esta, se usa la de low
local function cardImage(n, size)
  for _, dir in ipairs({ size, 'low' }) do
    local path = string.format('/game_tcgcards/cards/%s/%03d.png', dir, n)
    if g_resources.fileExists(path) then
      return path
    end
  end
  return '/game_tcgcards/images/back'
end

local function cardNumber(n)
  local official = tcgCardSet and tcgCardSet.official or 0
  if n <= official then
    return string.format('%03d/%d', n, official)
  end
  return string.format('%03d', n)
end

local function countOwned()
  local total = 0
  for _, n in ipairs(numbers) do
    if (owned[n] or 0) > 0 then total = total + 1 end
  end
  return total
end

-- ===================== Detalle de la carta =====================
local function attackText(card)
  local lines = {}
  for _, attack in ipairs(card.attacks or {}) do
    local cost = #(attack.cost or {}) > 0 and ('[' .. table.concat(attack.cost, ' ') .. '] ') or ''
    local damage = (attack.damage and attack.damage ~= '') and ('  ' .. attack.damage) or ''
    lines[#lines + 1] = cost .. attack.name .. damage
    if attack.effect and attack.effect ~= '' then
      lines[#lines + 1] = '   ' .. attack.effect
    end
  end
  for _, ability in ipairs(card.abilities or {}) do
    lines[#lines + 1] = tr('Ability: %s', ability.name)
    lines[#lines + 1] = '   ' .. (ability.effect or '')
  end
  if card.effect and card.effect ~= '' then
    lines[#lines + 1] = card.effect
  end
  return table.concat(lines, '\n')
end

-- cuantas son ligadas, para la ficha
local function boundText(n)
  return (bound[n] or 0) > 0 and ' (' .. tr('%d bound to you', bound[n]) .. ')' or ''
end

local function showDetail(n)
  selected = n
  local card = tcgCards[n]
  local count = owned[n] or 0
  local image = child('detailImage')
  image:setImageSource(cardImage(n, 'high'))
  image:setOpacity(count > 0 and 1.0 or 0.35)
  child('detailName'):setText(card.name)
  local info = cardNumber(n) .. '  -  ' .. (card.rarity or '')
  if card.hp then info = info .. '  -  ' .. card.hp .. ' PS' end
  child('detailInfo'):setText(info)
  local rarityLabel = child('detailInfo')
  rarityLabel:setColor(RARITY_COLORS[rarityKey(card.rarity)] or '#9aa4b2')
  child('detailText'):setText(attackText(card))
  child('detailIllustrator'):setText(card.illustrator and card.illustrator ~= '' and tr('Illus. %s', card.illustrator) or '')
  child('detailCount'):setText(count > 0 and tr('You have %d', count) .. boundText(n) or tr("You don't have it yet"))
  child('detailCount'):setColor(count > 0 and '#43a047' or '#8b95a5')
  for _, cell in ipairs(cells) do
    cell:setChecked(cell.cardNumber == n)
  end
end

-- ===================== Barajas =====================
-- las mismas reglas que comprueba el servidor al guardar
local function deckCount(name)
  local count = 0
  for _, n in ipairs(editing.cards) do
    if tcgCards[n].name == name then count = count + 1 end
  end
  return count
end

local function freeDeckId()
  for id = 1, maxDecks do
    local used = false
    for _, deck in ipairs(decks) do used = used or deck.id == id end
    if not used then return id end
  end
  return nil
end

local function openDeck(index)
  local total = #decks + (freeDeckId() and 1 or 0)
  deckIndex = (index - 1) % math.max(1, total) + 1
  local deck = decks[deckIndex]
  if deck then
    editing = { id = deck.id, name = deck.name, cards = {}, loan = deck.loan, problem = deck.problem }
    for _, n in ipairs(deck.cards) do editing.cards[#editing.cards + 1] = n end
  else
    editing = { id = freeDeckId(), name = '', cards = {}, new = true }
  end
  child('deckName'):setText(editing.name)
end

local function renderDeck()
  local cards = not deckMode and not rankedMode and not packsMode
  child('detailPanel'):setVisible(cards)
  for _, id in ipairs({ 'detailImage', 'detailName', 'detailInfo', 'detailCount', 'detailText', 'detailIllustrator' }) do
    child(id):setVisible(cards)
  end
  child('deckPanel'):setVisible(deckMode)
  if not deckMode or not editing then return end
  local own = not editing.loan
  child('deckName'):setEnabled(own)
  local status, color = tr('%d / %d cards', #editing.cards, DECK_SIZE), '#8b95a5'
  if editing.changed or editing.new then
    status, color = status .. ' - ' .. tr('not saved'), '#f2c14e'
  elseif editing.problem and editing.problem ~= '' then
    status, color = editing.problem, '#ff9d94'
  elseif editing.id == activeDeck then
    status, color = status .. ' - ' .. tr('in use'), '#43a047'
  end
  child('deckStatus'):setText(status)
  child('deckStatus'):setColor(color)
  local list = child('deckList')
  list:destroyChildren()
  local counts, order = {}, {}
  for _, n in ipairs(editing.cards) do
    if not counts[n] then order[#order + 1] = n end
    counts[n] = (counts[n] or 0) + 1
  end
  table.sort(order)
  for _, n in ipairs(order) do
    local row = g_ui.createWidget('TcgDeckRow', list)
    row:setText(counts[n] .. 'x  ' .. tcgCards[n].name)
    row:setColor(RARITY_COLORS[rarityKey(tcgCards[n].rarity)] or '#dfe8f3')
    if own then
      row:setTooltip(tr('Click: take one out'))
      row.onClick = function()
        for i, other in ipairs(editing.cards) do
          if other == n then table.remove(editing.cards, i) break end
        end
        editing.changed = true
        addEvent(renderDeck)
      end
    end
  end
  child('deckSave'):setEnabled(own)
  child('deckDelete'):setEnabled(own and not editing.new)
  child('deckUse'):setEnabled(not editing.new and not editing.changed and (editing.problem or '') == '' and editing.id ~= activeDeck)
end

local MAX_EX = 2

local function deckEx()
  local count = 0
  for _, n in ipairs(editing.cards) do
    if tcgCards[n].suffix == 'ex' then count = count + 1 end
  end
  return count
end

local function addToDeck(n)
  local card = tcgCards[n]
  if not editing or editing.loan then
    return modules.game_textmessage.displayFailureMessage(tr('Loaner decks can\'t be changed. Go to your new deck with the arrows.'))
  end
  if not card.hp and not card.trainerType then
    return modules.game_textmessage.displayFailureMessage(tr('Energy cards are not used: energy comes by itself.'))
  end
  local copies = 0
  for _, other in ipairs(editing.cards) do
    if other == n then copies = copies + 1 end
  end
  if #editing.cards >= DECK_SIZE then
    return modules.game_textmessage.displayFailureMessage(tr('The deck is full.'))
  end
  if copies >= (owned[n] or 0) or deckCount(card.name) >= (card.suffix == 'ex' and 1 or 2) then
    return modules.game_textmessage.displayFailureMessage(tr('You can\'t add more copies of %s.', card.name))
  end
  if card.suffix == 'ex' and deckEx() >= MAX_EX then
    return modules.game_textmessage.displayFailureMessage(tr('A deck can have at most %d ex cards.', MAX_EX))
  end
  editing.cards[#editing.cards + 1] = n
  editing.changed = true
  renderDeck()
end

function changeDeck(delta)
  openDeck(deckIndex + delta)
  renderDeck()
end

function saveDeck()
  if not editing or editing.loan then return end
  editing.name = child('deckName'):getText()
  g_game.talk('tcgalbum guardar ' .. editing.id .. ' ' .. table.concat(editing.cards, ',') .. ' ' .. editing.name)
end

function useDeck()
  if editing then g_game.talk('tcgalbum usar ' .. editing.id) end
end

function deleteDeck()
  if editing and not editing.new then g_game.talk('tcgalbum borrar ' .. editing.id) end
end

function practice()
  modules.game_tcgduel.practice()
end

local function onDecks(text)
  local wanted = editing and editing.id
  decks = {}
  for line in (text .. '\n'):gmatch('(.-)\n') do
    local active, max = line:match('^(%d+)|(%d+)$')
    if active then
      activeDeck, maxDecks = tonumber(active), tonumber(max)
    else
      local id, name, list, loan, problem = line:match('^(%d+)~([^~]*)~([^~]*)~(%d)~(.*)$')
      if id then
        local deck = { id = tonumber(id), name = name, cards = {}, loan = loan == '1', problem = problem }
        for n in list:gmatch('%d+') do
          if tcgCards[tonumber(n)] then deck.cards[#deck.cards + 1] = tonumber(n) end
        end
        decks[#decks + 1] = deck
      end
    end
  end
  local index
  for i, deck in ipairs(decks) do
    if deck.id == (wanted or activeDeck) then index = i end
  end
  openDeck(index or 1)
end

-- ===================== Clasificatorias =====================
local function split(line)
  local parts = {}
  for part in (line .. '|'):gmatch('(.-)|') do parts[#parts + 1] = part end
  return parts
end

local function onRanked(buffer)
  ranked = { top = {}, log = {} }
  for line in (buffer .. '\n'):gmatch('(.-)\n') do
    local p = split(line)
    if p[1] == 'rtop' then
      table.insert(ranked.top, { place = tonumber(p[2]), name = p[3], elo = tonumber(p[4]), rank = tonumber(p[5]), games = tonumber(p[6]), wins = tonumber(p[7]), me = p[8] == '1' })
    elseif p[1] == 'rlog' then
      table.insert(ranked.log, { won = p[2] == '1', name = p[3], change = tonumber(p[4]) or 0, date = p[5] })
    elseif p[1] == 'ranked' then
      for i, key in ipairs({ 'season', 'days', 'elo', 'games', 'wins', 'peak', 'rank', 'place', 'before', 'nextElo', 'week', 'weekGoal', 'weekPacks' }) do
        ranked[key] = tonumber(p[i + 1]) or 0
      end
    end
  end
end

local function rankName(rank)
  return modules.game_tcgduel.rankName(rank)
end

local function renderRanked()
  for _, id in ipairs({ 'cardGrid', 'prevButton', 'nextButton', 'pageLabel' }) do
    child(id):setVisible(not rankedMode and not packsMode)
  end
  child('rankedPanel'):setVisible(rankedMode)
  if not rankedMode or not ranked then return end
  child('emptyLabel'):setVisible(false)
  child('rankImage'):setImageSource('/game_tcgcards/images/rank' .. ranked.rank)
  child('rankName'):setText(rankName(ranked.rank))
  child('rankElo'):setText(tr('Elo %d', ranked.elo))
  child('rankNext'):setText(ranked.nextElo > 0 and tr('%d points to %s', ranked.nextElo - ranked.elo, rankName(ranked.rank + 1)) or tr('Highest rank'))
  local percent = ranked.games > 0 and math.floor(ranked.wins * 100 / ranked.games + 0.5) or 0
  local lines = {
    ranked.place > 0 and tr('Place: %d', ranked.place) or tr('Place: play your first match'),
    tr('Matches: %d - won %d (%d%%)', ranked.games, ranked.wins, percent),
    tr('Best Elo: %d', ranked.peak),
  }
  if ranked.before > 0 then lines[#lines + 1] = tr('Last season: %d', ranked.before) end
  child('rankStats'):setText(table.concat(lines, '\n'))
  child('rankSeason'):setText(tr('Season %d - ends in %d days', ranked.season, ranked.days) .. '\n' ..
    tr('This week: %d/%d matches for %d pack(s)', math.min(ranked.week, ranked.weekGoal), ranked.weekGoal, ranked.weekPacks))
  child('rankSearch'):setText(queueState == 0 and tr('Search ranked match') or tr('Leave the queue'))
  child('rankRules'):setColor(rankedMessage and '#ff9d94' or '#8b95a5')
  child('rankRules'):setText(rankedMessage or queueState == 1 and tr('Searching... you can close this window and keep playing.')
    or queueState == 2 and tr('Paused: go to a city or a Pokemon Center, with no wild Pokemon nearby and no open duels.')
    or tr('You play with the deck in use, in a city or a Pokemon Center. No bets; leaving counts as a loss. At most 3 matches a day against the same rival.'))

  local list = child('rankTop')
  list:destroyChildren()
  for _, entry in ipairs(ranked.top) do
    local row = g_ui.createWidget('TcgRankRow', list)
    row:getChildById('place'):setText(entry.place)
    row:getChildById('medal'):setImageSource('/game_tcgcards/images/rank' .. entry.rank)
    row:getChildById('name'):setText(entry.name)
    row:getChildById('name'):setColor(entry.me and '#f2c14e' or '#ffffff')
    row:getChildById('value'):setText(entry.elo)
    row:setTooltip(rankName(entry.rank) .. '\n' .. tr('Matches: %d - won %d (%d%%)', entry.games, entry.wins, math.floor(entry.wins * 100 / math.max(1, entry.games) + 0.5)))
  end
  child('rankTopEmpty'):setVisible(#ranked.top == 0)
  list = child('rankLog')
  list:destroyChildren()
  for _, entry in ipairs(ranked.log) do
    local row = g_ui.createWidget('TcgRankRow', list)
    row:getChildById('place'):setText(entry.won and tr('W') or tr('L'))
    row:getChildById('place'):setColor(entry.won and '#5fd08a' or '#ff9d94')
    row:getChildById('medal'):setVisible(false)
    row:getChildById('name'):setText(entry.name)
    row:getChildById('value'):setText((entry.change >= 0 and '+' or '') .. entry.change)
    row:getChildById('value'):setColor(entry.change >= 0 and '#5fd08a' or '#ff9d94')
    row:setTooltip(entry.date)
  end
  child('rankLogEmpty'):setVisible(#ranked.log == 0)
end

function searchRanked()
  rankedMessage = nil
  g_game.talk('tcgduelo clasificatoria ' .. (queueState == 0 and 'buscar' or 'salir'))
end

-- lo llama game_tcgduel al cambiar la cola
function onRankedQueue(state)
  queueState = state
  if state ~= 0 then rankedMessage = nil end
  if window and window:isVisible() and rankedMode then renderRanked() end
end

function onRankedMessage(text)
  rankedMessage = text ~= '' and text or nil
  if window and window:isVisible() and rankedMode then renderRanked() end
end

-- ===================== Sobres =====================
local CARD_W, CARD_H = 150, 206
local FLIP_STEPS = 6

local function later(callback, delay)
  revealEvents[#revealEvents + 1] = scheduleEvent(callback, delay)
end

local function stopReveal()
  for _, event in ipairs(revealEvents) do removeEvent(event) end
  revealEvents = {}
end

local RARITY_NAMES = {
  common = 'Common', uncommon = 'Uncommon', rare = 'Rare', double = 'ex', art = 'Full art', special = 'Special illustration', other = 'Common',
}
local GLOW = { rare = '#1e88e5', double = '#f2c14e', art = '#e040fb', special = '#ff5fa2' }

-- deja la carta boca arriba, con su rareza
local function showCard(slot, entry)
  slot:getChildById('image'):setImageSource(cardImage(entry.n, 'low'))
  slot:getChildById('image'):setWidth(CARD_W)
  slot:getChildById('name'):setText(tcgCards[entry.n].name)
  local label = slot:getChildById('rarity')
  label:setText(tr(RARITY_NAMES[entry.rarity] or 'Common') .. (entry.new and '  -  ' .. tr('NEW') or ''))
  label:setColor(entry.new and '#5fd08a' or GLOW[entry.rarity] or '#8b95a5')
  slot:setBackgroundColor(GLOW[entry.rarity] or '#00000000')
  slot:setTooltip(tcgCards[entry.n].name .. '  (' .. cardNumber(entry.n) .. ')\n' .. (tcgCards[entry.n].rarity or ''))
end

-- la carta se estrecha mostrando el dorso y se abre por la otra cara
local function flipCard(slot, entry, step)
  if slot:isDestroyed() then return end
  local image = slot:getChildById('image')
  local half = FLIP_STEPS / 2
  if step == half then
    image:setImageSource(cardImage(entry.n, 'low'))
  end
  if step >= FLIP_STEPS then
    entry.shown = true
    return showCard(slot, entry)
  end
  image:setWidth(math.max(4, math.floor(CARD_W * math.abs(half - step) / half)))
  later(function() flipCard(slot, entry, step + 1) end, 35)
end

local function renderPacks()
  child('packsPanel'):setVisible(packsMode)
  child('packsButton'):setText(tr('Packs (%d)', packs))
  child('packsButton'):setColor((packs > 0 or packsMode) and '#f2c14e' or '#dfe8f3')
  if not packsMode then return end
  child('emptyLabel'):setVisible(false)
  child('packsCount'):setText(packs == 1 and tr('You have 1 pack') or tr('You have %d packs', packs))
  child('packOpen'):setEnabled(packs > 0 and not waitingPack)
  child('packOpen'):setText(reveal and tr('Open another') or tr('Open pack'))
  child('packImage'):setVisible(not reveal)
  child('packImage'):setOpacity(packs > 0 and 1 or 0.35)
end

local function drawReveal()
  stopReveal()
  local list = child('packCards')
  list:destroyChildren()
  if not reveal then return end
  for i, entry in ipairs(reveal) do
    local slot = g_ui.createWidget('TcgPackCard', list)
    if entry.shown then
      showCard(slot, entry)
    else
      slot:getChildById('image'):setImageSource('/game_tcgcards/images/back')
      -- la quinta, la mejor, se hace esperar un poco mas
      later(function() flipCard(slot, entry, 1) end, 250 + 350 * (i - 1) + (i == #reveal and 450 or 0))
    end
  end
end

local function onOpened(rest)
  local left, list = rest:match('^(%d+)|(.*)$')
  packs = tonumber(left) or packs
  waitingPack = false
  reveal = {}
  for n, new, rarity in (list or ''):gmatch('(%d+):(%d):(%a+)') do
    if tcgCards[tonumber(n)] then
      reveal[#reveal + 1] = { n = tonumber(n), new = new == '1', rarity = rarity }
    end
  end
  if packsMode and window:isVisible() then
    renderPacks()
    drawReveal()
  end
end

function openPack()
  if packs < 1 or waitingPack then return end
  waitingPack = true
  -- si el servidor no contesta, el boton vuelve a funcionar
  scheduleEvent(function()
    if waitingPack then waitingPack = false if window and packsMode then renderPacks() end end
  end, 3000)
  renderPacks()
  g_game.talk('tcgalbum sobre')
end

-- ===================== Album =====================
local function applyFilter()
  filtered = {}
  for _, n in ipairs(numbers) do
    local have = (owned[n] or 0) > 0
    if (filter == 'all' and not deckMode) or ((filter == 'mine' or deckMode) and have) or (filter == 'missing' and not have) then
      filtered[#filtered + 1] = n
    end
  end
  local pages = math.max(1, math.ceil(#filtered / PER_PAGE))
  page = math.max(1, math.min(page, pages))
end

local function render()
  if not window or not tcgCards then return end
  applyFilter()
  local pages = math.max(1, math.ceil(#filtered / PER_PAGE))
  local grid = child('cardGrid')
  grid:destroyChildren()
  cells = {}
  for i = 1, PER_PAGE do
    local n = filtered[(page - 1) * PER_PAGE + i]
    if not n then break end
    local card = tcgCards[n]
    local count = owned[n] or 0
    local cell = g_ui.createWidget('TcgCardCell', grid)
    cell.cardNumber = n
    local image = cell:getChildById('image')
    image:setImageSource(cardImage(n, 'low'))
    image:setOpacity(count > 0 and 1.0 or 0.25)
    local badge = cell:getChildById('count')
    badge:setText('x' .. count)
    badge:setVisible(count > 1)
    cell:getChildById('number'):setText(string.format('%03d', n))
    cell:setTooltip(card.name .. '  (' .. cardNumber(n) .. ')\n' .. (card.rarity or '') .. '\n' .. (count > 0 and tr('You have %d', count) .. boundText(n) or tr("You don't have it yet")))
    cell:setChecked(n == selected)
    cell.onClick = function()
      if deckMode then addToDeck(n) else showDetail(n) end
    end
    cells[#cells + 1] = cell
  end
  child('pageLabel'):setText(tr('Page %d / %d', page, pages))
  child('prevButton'):setEnabled(page > 1)
  child('nextButton'):setEnabled(page < pages)
  local total = #numbers
  local have = countOwned()
  child('progressLabel'):setText(tr('%d / %d cards', have, total))
  local bar = child('progressFill')
  local barWidth = child('progressBar'):getWidth()
  bar:setWidth(total > 0 and math.floor(barWidth * have / total) or 0)
  child('emptyLabel'):setText(total == 0 and tr('Card data has not been downloaded yet.') or tr('No cards in this list.'))
  child('emptyLabel'):setVisible(#filtered == 0)
  child('filterDecks'):setChecked(deckMode)
  for _, id in ipairs({'filterAll', 'filterMine', 'filterMissing'}) do
    child(id):setChecked(not deckMode and not rankedMode and not packsMode and ((id == 'filterAll' and filter == 'all') or (id == 'filterMine' and filter == 'mine') or (id == 'filterMissing' and filter == 'missing')))
  end
  child('filterRanked'):setChecked(rankedMode)
  renderDeck()
  renderRanked()
  renderPacks()
  if deckMode or rankedMode or packsMode then return end
  if selected then
    showDetail(selected)
  elseif filtered[1] then
    showDetail(filtered[1])
  end
end

function setFilter(value)
  -- las barajas se piden al servidor al entrar en ellas
  deckMode = value == 'decks'
  rankedMode = value == 'ranked'
  rankedMessage = nil
  local wasPacks = packsMode
  packsMode = value == 'packs'
  if wasPacks and not packsMode then
    stopReveal()
    reveal = nil
    child('packCards'):destroyChildren()
  end
  if packsMode then
    page = 1
    return render()
  end
  if rankedMode then
    g_game.talk('tcgduelo clasificatoria ver')
  elseif deckMode then
    g_game.talk('tcgalbum barajas')
  else
    filter = value
  end
  page = 1
  render()
end

function changePage(delta)
  page = page + delta
  render()
end

-- ===================== Servidor =====================
function onTcgOpcode(protocol, opcode, buffer)
  local kind, rest = buffer:match('^(%a+)|?(.*)$')
  if kind == 'all' then
    owned, bound = {}, {}
    for n, c, b in rest:gmatch('(%d+):(%d+):(%d+)') do
      owned[tonumber(n)] = tonumber(c)
      bound[tonumber(n)] = tonumber(b)
    end
  elseif kind == 'set' then
    local n, c, b = rest:match('^(%d+)|(%d+)|(%d+)$')
    if n then owned[tonumber(n)], bound[tonumber(n)] = tonumber(c), tonumber(b) end
  elseif kind == 'packs' then
    packs = tonumber(rest) or 0
  elseif kind == 'opened' then
    onOpened(rest)
  elseif kind == 'decks' then
    onDecks(rest)
  elseif kind == 'ranked' then
    onRanked(buffer)
  elseif kind == 'open' then
    show(true)
    return
  elseif kind == 'catch' then
    return onCatchToast(rest)
  elseif kind == 'reveal' then
    return onCardReveal(rest)
  end
  if window and window:isVisible() then
    -- el ancho de la barra se conoce despues del layout
    scheduleEvent(render, 1)
  end
end

-- fromServer: el servidor ya ha mandado el album justo antes
function show(fromServer)
  if not g_game.isOnline() then return end
  window:show()
  window:raise()
  window:focus()
  if cardsButton then cardsButton:setOn(true) end
  if not fromServer then
    g_game.talk('tcgalbum abrir')
  end
  scheduleEvent(render, 1)
end

function hide()
  window:hide()
  if cardsButton then cardsButton:setOn(false) end
end

function toggle()
  if window:isVisible() then hide() else show() end
end

function onGameEnd()
  hide()
  clearCatchToasts()
  clearCardReveal()
  owned, bound = {}, {}
  selected = nil
  stopReveal()
  packsMode, packs, reveal, waitingPack = false, 0, nil, false
  child('packCards'):destroyChildren()
  deckMode, decks, editing = false, {}, nil
  rankedMode, ranked, queueState = false, nil, 0
end

function init()
  numbers = {}
  for n in pairs(tcgCards or {}) do
    numbers[#numbers + 1] = n
  end
  table.sort(numbers)

  initCatchToast()
  initCardReveal()
  window = g_ui.displayUI('tcgcards')
  window:hide()
  child('windowTitle'):setText(tr('Card binder') .. ' - ' .. tcgCardSet.name)
  child('filterAll'):setText(tr('All cards'))
  child('filterMine'):setText(tr('My cards'))
  child('filterMissing'):setText(tr('Missing cards'))
  child('filterDecks'):setText(tr('Decks'))
  child('filterRanked'):setText(tr('Ranked'))
  child('packsButton'):setText(tr('Packs (%d)', 0))
  child('packsHelp'):setText(tr('How to get packs:\n- 1 for each Gym Leader you beat\n- every week, depending on your ranked rank\n- logging in: days 7, 14, 21 and 28 of each month'))
  child('packsInside'):setText(tr('Each pack has 5 cards: 2 common, 1 uncommon, 1 Trainer and 1 rare or better (20%% ex, 4%% full art, 1%% special illustration).'))
  child('rankTopTitle'):setText(tr('Best of the season'))
  child('rankLogTitle'):setText(tr('Your last matches'))
  child('rankTopEmpty'):setText(tr('Nobody has played yet.'))
  child('rankLogEmpty'):setText(tr('You have not played yet.'))
  child('deckSave'):setText(tr('Save'))
  child('deckUse'):setText(tr('Use this deck'))
  child('deckDelete'):setText(tr('Delete'))
  child('deckPractice'):setText(tr('Practice'))
  child('deckName').onTextChange = function(widget, text)
    if editing and not editing.loan and text ~= editing.name then
      editing.name = text
      editing.changed = true
      renderDeck()
    end
  end
  child('prevButton'):setText(tr('< Previous'))
  child('nextButton'):setText(tr('Next >'))
  -- boton de la barra de arriba (el orden esta en client_topmenu: gameButtonOrder)
  cardsButton = modules.client_topmenu.addRightGameToggleButton('tcgCardsButton', tr('Cards'),
    '/game_tcgcards/images/button', toggle)
  cardsButton:setOn(false)

  ProtocolGame.registerExtendedOpcode(OPCODE_TCG, onTcgOpcode)
  connect(g_game, { onGameEnd = onGameEnd })
end

function terminate()
  ProtocolGame.unregisterExtendedOpcode(OPCODE_TCG)
  disconnect(g_game, { onGameEnd = onGameEnd })
  clearCatchToasts()
  clearCardReveal()
  window:destroy()
  if cardsButton then cardsButton:destroy() end
end
