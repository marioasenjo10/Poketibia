-- Escena inicial del Profesor Oak (sustituye a las ventanas modales de la intro).
-- El servidor manda por el opcode 91 (data/lib/core/progression.lua):
--   show|textoBienvenida|textoAventura|nombre;tipos;texto|nombre;tipos;texto...
--   done|nombre|textoDespedida
-- y las escenas de la Liga (data/lib/core/professions.lua):
--   champion|jugador|Pokemon,Pokemon...|1 si le falta elegir profesion
--   profession|new o change|profesionActual
--   profdone|Profesion  o  proferror|motivo   (el cliente contesta "pkdprof choose <Profesion>")
-- y el cliente contesta con el comando oculto "progressionintro elegir <n>" / "progressionintro aspecto".
-- Las ilustraciones son las de la Pokedex (/game_pokedex/artwork/<nombre>.png).

local OPCODE_INTRO = 91

local TYPE_COLORS = {
  Planta = '#43a047', Veneno = '#8e24aa', Fuego = '#e53935', Agua = '#1e88e5',
  Electrico = '#f9a825', Normal = '#8d8d8d', Volador = '#5c9ded', Bicho = '#7cb342',
  Roca = '#a1887f', Tierra = '#c49a52', Lucha = '#c62828', Psiquico = '#ec407a',
}

-- Los textos los pone el cliente (asi salen en tu idioma desde la primera pantalla, antes de que el
-- servidor sepa cual es). Del servidor solo se usan los nombres y los tipos de los iniciales.
local TYPE_LABELS = {Planta = 'Grass', Veneno = 'Poison', Fuego = 'Fire', Agua = 'Water', Electrico = 'Electric',
  Normal = 'Normal', Volador = 'Flying', Bicho = 'Bug', Roca = 'Rock', Tierra = 'Ground', Lucha = 'Fighting', Psiquico = 'Psychic'}

local STARTER_TEXTS = {
  Bulbasaur = 'Sturdy and easy to raise. A good choice against Brock.',
  Charmander = 'Hits hard, but will struggle against Rock Pokemon.',
  Squirtle = 'High defense and well balanced. The easiest one against Brock.',
  Pikachu = 'Fast and brave. Electricity does not affect Ground types.',
}

local function typeLabel(name)
  return TYPE_LABELS[name] and tr(TYPE_LABELS[name]) or name
end

local function typeLabels(types)
  return (types:gsub('[^/]+', typeLabel))
end

overlay = nil

local cancelReveal
local welcomeText, adventureText = '', ''
local starters = {}
local selected = nil
local page = nil
local doneName, doneText = nil, nil
local professionError = ''
local enterAction = nil

local function child(id)
  return overlay:recursiveGetChildById(id)
end

local function split(text, sep)
  local parts = {}
  for part in (text .. sep):gmatch('(.-)' .. sep:gsub('%p', '%%%0')) do
    parts[#parts + 1] = part
  end
  return parts
end

local function artworkFor(name)
  if not name or name == '' then return nil end
  local path = '/game_pokedex/artwork/' .. name:lower() .. '.png'
  if g_resources.fileExists(path) then return path end
  return nil
end

local function setArt(widget, name)
  local path = artworkFor(name)
  if path then
    widget:setImageSource(path)
    widget:show()
  else
    widget:hide()
  end
end

local function addTypeChips(parent, types)
  parent:destroyChildren()
  for _, t in ipairs(split(types or '', '/')) do
    local chip = g_ui.createWidget('IntroTypeChip', parent)
    chip:setText(typeLabel(t))
    chip:setWidth(chip:getTextSize().width + 18)
    chip:setImageColor(TYPE_COLORS[t] or '#3a3f47')
  end
end

local function setButtons(primaryText, primaryAction, secondaryText, secondaryAction)
  local primary = child('primaryButton')
  local secondary = child('secondaryButton')
  primary:setText(primaryText)
  primary.onClick = primaryAction
  primary:setEnabled(primaryAction ~= nil)
  if secondaryText then
    secondary:setText(secondaryText)
    secondary.onClick = secondaryAction
    secondary:show()
  else
    secondary:hide()
  end
  enterAction = primaryAction
end

local showPage
local leaguePage

local function buildTeaser()
  local teaser = child('teaser')
  teaser:destroyChildren()
  for _, starter in ipairs(starters) do
    local art = g_ui.createWidget('UIWidget', teaser)
    art:setSize({ width = 140, height = 140 })
    art:setImageSmooth(true)
    art:setPhantom(true)
    setArt(art, starter.name)
  end
end

local function selectCard(index)
  selected = index
  for i, card in ipairs(child('cards'):getChildren()) do
    if i == index then
      card:setBorderColor('#f2c14e')
      card:setBackgroundColor('#2a2f3a')
    else
      card:setBorderColor('#2c3039')
      card:setBackgroundColor('#1b1e24')
    end
  end
  setButtons(tr('Choose %s', starters[index].name), function() showPage('confirm') end)
end

local function buildCards()
  local cards = child('cards')
  cards:destroyChildren()
  for i, starter in ipairs(starters) do
    local card = g_ui.createWidget('StarterCard', cards)
    setArt(card:getChildById('art'), starter.name)
    card:getChildById('name'):setText(starter.name)
    addTypeChips(card:getChildById('chips'), starter.types)
    card:getChildById('text'):setText(STARTER_TEXTS[starter.name] and tr(STARTER_TEXTS[starter.name]) or starter.text)
    card.onClick = function() selectCard(i) end
    card.onDoubleClick = function() selectCard(i) showPage('confirm') end
  end
end

showPage = function(name)
  page = name
  local teaser, cards, bigArt, message = child('teaser'), child('cards'), child('bigArt'), child('message')
  teaser:hide() cards:hide() bigArt:hide() message:show()
  child('team'):hide() child('profCards'):hide()
  message:setHeight(120)

  if name == 'welcome' then
    child('stepLabel'):setText('1 / 3')
    teaser:show()
    message:setText(tr('Hello! Welcome to the world of Pokemon. My name is Oak, but everyone calls me the Pokemon Professor.\n\nThis world is full of creatures called Pokemon. Some people keep them as partners, others battle with them... and I study them.'))
    setButtons(tr('Continue'), function() showPage('adventure') end)
  elseif name == 'adventure' then
    child('stepLabel'):setText('2 / 3')
    teaser:show()
    message:setText(tr('Your adventure starts today. Your goal: travel through Kanto city by city, beat the Gym Leaders and win their badges.\n\nBut you cannot go alone: the tall grass is full of wild Pokemon. I have four Pokemon with me. Choose your partner.'))
    setButtons(tr('Choose a Pokemon'), function() showPage('choose') end, tr('Back'), function() showPage('welcome') end)
  elseif name == 'choose' then
    child('stepLabel'):setText('3 / 3')
    cards:show()
    message:setHeight(40)
    message:setText(tr('Which will be your first Pokemon? Click a card to choose it.'))
    if selected then
      selectCard(selected)
    else
      setButtons(tr('Pick a Pokemon'), nil)
    end
  elseif name == 'confirm' then
    local starter = starters[selected]
    if not starter then return showPage('choose') end
    bigArt:show()
    setArt(bigArt, starter.name)
    message:setHeight(90)
    message:setText(tr('So you choose %s, of the %s type.', starter.name, typeLabels(starter.types)) .. '\n' ..
      (STARTER_TEXTS[starter.name] and tr(STARTER_TEXTS[starter.name]) or starter.text) ..
      '\n\n' .. tr('Are you sure you want %s?', starter.name))
    setButtons(tr('Yes, I want it'), function()
      setButtons('...', nil)
      g_game.talk('progressionintro elegir ' .. selected)
    end, tr('Another one'), function() showPage('choose') end)
  elseif name:find('^prof') or name == 'champion' then
    leaguePage(name, message)
  elseif name == 'done' then
    child('stepLabel'):setText('')
    bigArt:show()
    setArt(bigArt, doneName)
    message:setHeight(120)
    message:setText(tr('%s looks very happy to go with you!\n\nI am also giving you Poke Balls and potions. Before going into the grass, visit Julie at the Pokemon Center in Pallet Town: she will teach you how to catch.\n\nYour goals are in the Tasks panel (top bar). One last thing: how do you look?', doneName or ''))
    setButtons(tr('Choose my look'), function()
      g_game.talk('progressionintro aspecto')
      hide()
    end)
  end
end

-- ===================== Liga: campeon y profesion =====================

-- los textos con % van con %% porque tr() usa string.format
local PROFESSIONS = {
  { name = 'Hunter', art = 'Scyther', tag = 'Attack', color = '#e53935',
    text = '+10%% attack, basic hits included. Rune: takes 15%% of a wild Pokemon\'s health.' },
  { name = 'Knight', art = 'Snorlax', tag = 'Defense', color = '#607d8b',
    text = '+12%% health, 10%% less damage from wild ones and Leaders. Rune: 3 s invulnerable.' },
  { name = 'Catcher', art = 'Persian', tag = 'Capture', color = '#f9a825',
    text = '+20%% catch chance, more shinies near you (3%%). Shiny elixir: 4%% for 10 min.' },
  { name = 'Druid', art = 'Chansey', tag = 'Healing', color = '#ec407a',
    text = '+25%% potions; Recover, Soft-Boiled and Synthesis x2. Ability: area heal and Paralysis.' },
  { name = 'Explorer', art = 'Pidgeot', tag = 'Adventure', color = '#43a047',
    text = '+10%% exp, +20%% loot, free dens, Teleport with no wait. Speed rune.' },
}

local champion = { name = '', team = {}, needsChoice = false }
local professionMode, currentProfession, chosenProfession = 'new', '', nil
local revealEvents = {}

cancelReveal = function()
  for _, event in ipairs(revealEvents) do
    removeEvent(event)
  end
  revealEvents = {}
end

-- los miembros del equipo aparecen uno detras de otro
local function buildTeam()
  cancelReveal()
  local team = child('team')
  team:destroyChildren()
  local count = math.max(1, #champion.team)
  team:setWidth(count * 128 + (count - 1) * 6)
  for i, name in ipairs(champion.team) do
    local member = g_ui.createWidget('HallMember', team)
    local art = member:getChildById('art')
    setArt(art, artworkFor(name) and name or name:gsub('^Shiny ', ''))
    member:getChildById('name'):setText(name)
    member:setOpacity(0)
    revealEvents[#revealEvents + 1] = scheduleEvent(function()
      if overlay and overlay:isVisible() and not member:isDestroyed() then
        g_effects.fadeIn(member, 500)
      end
    end, 300 + (i - 1) * 550)
  end
end

local function professionByName(name)
  for _, profession in ipairs(PROFESSIONS) do
    if profession.name == name then return profession end
  end
  return nil
end

local function selectProfession(profession)
  chosenProfession = profession
  for _, card in ipairs(child('profCards'):getChildren()) do
    local active = card.profession == profession.name
    card:setBorderColor(active and '#f2c14e' or '#2c3039')
    card:setBackgroundColor(active and '#2a2f3a' or '#1b1e24')
  end
  setButtons(tr('Choose %s', profession.name), function() showPage('profconfirm') end, tr('Close'), hide)
end

local function buildProfessionCards()
  local cards = child('profCards')
  cards:destroyChildren()
  local count = 0
  for _, profession in ipairs(PROFESSIONS) do
    if profession.name ~= currentProfession then
      count = count + 1
      local card = g_ui.createWidget('ProfessionCard', cards)
      card.profession = profession.name
      setArt(card:getChildById('art'), profession.art)
      card:getChildById('name'):setText(profession.name)
      local chip = g_ui.createWidget('IntroTypeChip', card:getChildById('chips'))
      chip:setText(tr(profession.tag))
      chip:setWidth(chip:getTextSize().width + 18)
      chip:setImageColor(profession.color)
      card:getChildById('text'):setText(tr(profession.text))
      card.onClick = function() selectProfession(profession) end
      card.onDoubleClick = function() selectProfession(profession) showPage('profconfirm') end
    end
  end
  cards:setWidth(count * 148 + (count - 1) * 8)
end

leaguePage = function(name, message)
  if name == 'champion' then
    child('stepLabel'):setText('')
    child('team'):show()
    buildTeam()
    message:setHeight(120)
    message:setText(tr('Incredible, %s! You have beaten the Elite Four and the Champion. You are the new Champion of the Pokemon League!\n\nThese are the partners who made it with you. From today their names are written in the Hall of Fame.', champion.name))
    if champion.needsChoice then
      setButtons(tr('Continue'), function() showPage('profintro') end)
    else
      setButtons(tr('Thank you!'), hide)
    end
  elseif name == 'profintro' then
    child('stepLabel'):setText('')
    child('team'):show()
    for _, member in ipairs(child('team'):getChildren()) do
      member:setOpacity(1)
    end
    message:setHeight(120)
    message:setText(tr('A Champion does not stop here. From now on you can follow a profession, and each one is needed in the world: some quests are hard without a Knight or a Druid.\n\nThink it over: changing it later requires a Profession Certificate.'))
    setButtons(tr('See the professions'), function() showPage('profchoose') end, tr('Back'), function() showPage('champion') end)
  elseif name == 'profchoose' then
    child('stepLabel'):setText('')
    child('profCards'):show()
    message:setHeight(40)
    if professionMode == 'change' then
      message:setText(tr('Which profession do you want now? Your certificate is only used when you confirm.'))
    else
      message:setText(tr('Which will be your profession? Click a card to choose it.'))
    end
    chosenProfession = nil
    buildProfessionCards()
    setButtons(tr('Pick a profession'), nil, tr('Close'), hide)
  elseif name == 'profconfirm' then
    if not chosenProfession then return showPage('profchoose') end
    local profession = chosenProfession
    child('stepLabel'):setText('')
    child('bigArt'):show()
    setArt(child('bigArt'), profession.art)
    message:setHeight(90)
    message:setText(profession.name .. ': ' .. tr(profession.text) .. '\n\n' .. tr('Do you want to be a %s?', profession.name))
    setButtons(tr('Yes, I want it'), function()
      setButtons('...', nil, tr('Close'), hide)
      g_game.talk('pkdprof choose ' .. profession.name)
    end, tr('Another one'), function() showPage('profchoose') end)
  elseif name == 'proferror' then
    child('stepLabel'):setText('')
    child('bigArt'):show()
    setArt(child('bigArt'), chosenProfession and chosenProfession.art)
    message:setHeight(90)
    message:setText(professionError)
    setButtons(tr('Try again'), function() showPage('profconfirm') end, tr('Close'), hide)
  elseif name == 'profdone' then
    local profession = professionByName(currentProfession)
    child('stepLabel'):setText('')
    child('bigArt'):show()
    setArt(child('bigArt'), profession and profession.art)
    message:setHeight(120)
    message:setText(tr('Congratulations! You are now a %s.\n\nType !profesion whenever you want to remember what it gives you.', currentProfession))
    setButtons(tr('Let\'s go!'), hide)
  end
end

local function open()
  if not overlay then return end
  overlay:show()
  overlay:raise()
  overlay:focus()
end

function hide()
  cancelReveal()
  if overlay then overlay:hide() end
end

function onIntroOpcode(protocol, opcode, buffer)
  local parts = split(buffer or '', '|')
  if parts[1] == 'show' then
    welcomeText, adventureText = parts[2] or '', parts[3] or ''
    starters = {}
    for i = 4, #parts do
      local f = split(parts[i], ';')
      starters[#starters + 1] = { name = f[1], types = f[2] or '', text = f[3] or '' }
    end
    selected = nil
    buildTeaser()
    buildCards()
    open()
    showPage('welcome')
  elseif parts[1] == 'done' then
    doneName, doneText = parts[2], parts[3]
    open()
    showPage('done')
  elseif parts[1] == 'champion' then
    champion = { name = parts[2] or '', team = {}, needsChoice = parts[4] == '1' }
    for _, name in ipairs(split(parts[3] or '', ',')) do
      if name ~= '' then champion.team[#champion.team + 1] = name end
    end
    professionMode, currentProfession = 'new', ''
    open()
    showPage('champion')
  elseif parts[1] == 'profession' then
    professionMode, currentProfession = parts[2] or 'new', parts[3] or ''
    open()
    showPage('profchoose')
  elseif parts[1] == 'proferror' then
    professionError = parts[2] or ''
    open()
    showPage('proferror')
  elseif parts[1] == 'profdone' then
    currentProfession = parts[2] or ''
    open()
    showPage('profdone')
  end
end

function init()
  overlay = g_ui.displayUI('intro')
  overlay:hide()
  -- Enter = boton principal; Escape cierra (se vuelve a abrir hablando con el Profesor Oak)
  overlay.onKeyDown = function(widget, keyCode, keyboardModifiers)
    if keyCode == KeyEscape then
      if page ~= 'done' then hide() end
      return true
    elseif keyCode == KeyEnter or keyCode == KeyReturn then
      if enterAction then enterAction() end
      return true
    end
    return false
  end
  ProtocolGame.registerExtendedOpcode(OPCODE_INTRO, onIntroOpcode)
  connect(g_game, { onGameEnd = hide })
end

function terminate()
  ProtocolGame.unregisterExtendedOpcode(OPCODE_INTRO)
  disconnect(g_game, { onGameEnd = hide })
  if overlay then overlay:destroy() overlay = nil end
end
