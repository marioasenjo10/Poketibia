-- Escenas del gimnasio. Las pide el servidor por el opcode 93 (data/lib/core/gymfight.lua):
--   vs|<lider>|<segundos>|<pokemon del lider,...>|<pokemon del retador,...>   antes del combate
--   win|<lider>|<1 si gana la medalla, 0 en la revancha>                      al ganar
-- Enter, Escape o un clic la cierran (la cuenta atras del combate la lleva el servidor y no cambia).

-- Cada lider nuevo se anade aqui, con su dibujo en images/<lider>.png y su medalla en images/badge_<lider>.png
local LEADERS = {
  brock = {
    name = 'Brock',
    art = 'images/brock',
    artWidth = 180, artHeight = 412,
    color = '#5a4127d0',
    title = function() return tr('Pewter City Gym Leader') end,
    quote = function() return tr('My defense is as hard as a rock. Show me what you can do!') end,
    words = function() return tr('I underestimated you. Take this badge as proof of your victory.') end,
    rematchWords = function() return tr('Good battle. You are still very strong.') end,
    badge = function() return tr('Boulder Badge') end,
  },
  misty = {
    name = 'Misty',
    art = 'images/misty',
    artWidth = 215, artHeight = 412,
    color = '#0f6d7ed0',
    title = function() return tr('Cerulean City Gym Leader') end,
    quote = function() return tr('My water team goes all out. Can you keep up?') end,
    words = function() return tr('Wow, you are really good. The Cascade Badge is yours!') end,
    rematchWords = function() return tr('Good battle. You are still very strong.') end,
    badge = function() return tr('Cascade Badge') end,
  },
  surge = {
    name = 'Lt. Surge',
    art = 'images/surge',
    artWidth = 203, artHeight = 412,
    color = '#7a6a1ed0',
    title = function() return tr('Vermilion City Gym Leader') end,
    quote = function() return tr('Electricity never sleeps, and neither does my team. Ready for a shock?') end,
    words = function() return tr('That was electric! The Thunder Badge is yours.') end,
    rematchWords = function() return tr('Good battle. You are still very strong.') end,
    badge = function() return tr('Thunder Badge') end,
  },
  erika = {
    name = 'Erika',
    art = 'images/erika',
    artWidth = 157, artHeight = 412,
    color = '#2f6b3ad0',
    title = function() return tr('Celadon City Gym Leader') end,
    quote = function() return tr('Flowers look delicate, but their roots run deep. Shall we begin?') end,
    words = function() return tr('A lovely battle. Please accept the Rainbow Badge.') end,
    rematchWords = function() return tr('Good battle. You are still very strong.') end,
    badge = function() return tr('Rainbow Badge') end,
  },
  koga = {
    name = 'Koga',
    art = 'images/koga',
    artWidth = 216, artHeight = 412,
    color = '#54306ed0',
    title = function() return tr('Fuchsia City Gym Leader') end,
    quote = function() return tr('You will not see my poison coming. Keep your guard up!') end,
    words = function() return tr('You saw through every trick. Take the Soul Badge.') end,
    rematchWords = function() return tr('Good battle. You are still very strong.') end,
    badge = function() return tr('Soul Badge') end,
  },
  sabrina = {
    name = 'Sabrina',
    art = 'images/sabrina',
    artWidth = 203, artHeight = 412,
    color = '#7a2f73d0',
    title = function() return tr('Saffron City Gym Leader') end,
    quote = function() return tr('I already saw how this battle ends. Prove me wrong.') end,
    words = function() return tr('You changed the future I saw. The Marsh Badge is yours.') end,
    rematchWords = function() return tr('Good battle. You are still very strong.') end,
    badge = function() return tr('Marsh Badge') end,
  },
  blaine = {
    name = 'Blaine',
    art = 'images/blaine',
    artWidth = 211, artHeight = 412,
    color = '#8a3216d0',
    title = function() return tr('Cinnabar Island Gym Leader') end,
    quote = function() return tr('Here is a riddle: what burns hotter than a volcano? My team!') end,
    words = function() return tr('You put out my flames! You earned the Volcano Badge.') end,
    rematchWords = function() return tr('Good battle. You are still very strong.') end,
    badge = function() return tr('Volcano Badge') end,
  },
  giovanni = {
    name = 'Giovanni',
    art = 'images/giovanni',
    artWidth = 193, artHeight = 412,
    color = '#4d3b28d0',
    title = function() return tr('Viridian City Gym Leader') end,
    quote = function() return tr('You have come far. Here, the ground itself is on my side.') end,
    words = function() return tr('An impressive battle. The Earth Badge is yours.') end,
    rematchWords = function() return tr('Good battle. You are still very strong.') end,
    badge = function() return tr('Earth Badge') end,
  },
  -- Johto
  falkner = {
    name = 'Falkner',
    art = 'images/falkner',
    artWidth = 190, artHeight = 412,
    color = '#2f5f96d0',
    title = function() return tr('Violet City Gym Leader') end,
    quote = function() return tr('My birds own this sky. Try to keep your feet on the ground!') end,
    words = function() return tr('You flew right through my storm. The Zephyr Badge is yours!') end,
    rematchWords = function() return tr('Good battle. You are still very strong.') end,
    badge = function() return tr('Zephyr Badge') end,
  },
  bugsy = {
    name = 'Bugsy',
    art = 'images/bugsy',
    artWidth = 177, artHeight = 412,
    color = '#5f7f2fd0',
    title = function() return tr('Azalea Town Gym Leader') end,
    quote = function() return tr('Small bugs, big surprises. Let me show you my collection!') end,
    words = function() return tr('I have to write all of this down. The Hive Badge is yours!') end,
    rematchWords = function() return tr('Good battle. You are still very strong.') end,
    badge = function() return tr('Hive Badge') end,
  },
  whitney = {
    name = 'Whitney',
    art = 'images/whitney',
    artWidth = 215, artHeight = 412,
    color = '#b2486cd0',
    title = function() return tr('Goldenrod City Gym Leader') end,
    quote = function() return tr('They are cute, they are fluffy and they are going to flatten you!') end,
    words = function() return tr('I am not crying! Take it, the Plain Badge is yours!') end,
    rematchWords = function() return tr('Good battle. You are still very strong.') end,
    badge = function() return tr('Plain Badge') end,
  },
  morty = {
    name = 'Morty',
    art = 'images/morty',
    artWidth = 172, artHeight = 412,
    color = '#5a3f8cd0',
    title = function() return tr('Ecruteak City Gym Leader') end,
    quote = function() return tr('The candles went out by themselves. My ghosts are ready.') end,
    words = function() return tr('You saw through the fog. The Fog Badge is yours.') end,
    rematchWords = function() return tr('Good battle. You are still very strong.') end,
    badge = function() return tr('Fog Badge') end,
  },
  chuck = {
    name = 'Chuck',
    art = 'images/chuck',
    artWidth = 241, artHeight = 412,
    color = '#8c4a2cd0',
    title = function() return tr('Cianwood City Gym Leader') end,
    quote = function() return tr('The waves never beat me. Let us see if you can!') end,
    words = function() return tr('What a punch! The Storm Badge is yours!') end,
    rematchWords = function() return tr('Good battle. You are still very strong.') end,
    badge = function() return tr('Storm Badge') end,
  },
  jasmine = {
    name = 'Jasmine',
    art = 'images/jasmine',
    artWidth = 192, artHeight = 412,
    color = '#5f7484d0',
    title = function() return tr('Olivine City Gym Leader') end,
    quote = function() return tr('Steel is quiet, but it never gives way.') end,
    words = function() return tr('Your will is stronger than my steel. The Mineral Badge is yours.') end,
    rematchWords = function() return tr('Good battle. You are still very strong.') end,
    badge = function() return tr('Mineral Badge') end,
  },
  pryce = {
    name = 'Pryce',
    art = 'images/pryce',
    artWidth = 217, artHeight = 412,
    color = '#2f6f9ad0',
    title = function() return tr('Mahogany Town Gym Leader') end,
    quote = function() return tr('I have outlasted many winters. Will you outlast this one?') end,
    words = function() return tr('You melted an old heart. The Glacier Badge is yours.') end,
    rematchWords = function() return tr('Good battle. You are still very strong.') end,
    badge = function() return tr('Glacier Badge') end,
  },
  clair = {
    name = 'Clair',
    art = 'images/clair',
    artWidth = 226, artHeight = 412,
    color = '#2f4c96d0',
    title = function() return tr('Blackthorn City Gym Leader') end,
    quote = function() return tr('Seven badges mean nothing up here. Kneel or fly!') end,
    words = function() return tr('The dragons have accepted you. The Rising Badge is yours!') end,
    rematchWords = function() return tr('Good battle. You are still very strong.') end,
    badge = function() return tr('Rising Badge') end,
  },
  -- Alto Mando de la Liga: solo la presentacion (al ganar se pasa a la sala siguiente)
  lorelei = {
    name = 'Lorelei',
    art = 'images/lorelei',
    artWidth = 186, artHeight = 412,
    color = '#2b6a8ed0',
    title = function() return tr('Elite Four - Ice type') end,
    quote = function() return tr('Nothing escapes the cold. Let us see how long you can stand it.') end,
  },
  bruno = {
    name = 'Bruno',
    art = 'images/bruno',
    artWidth = 222, artHeight = 412,
    color = '#7a4326d0',
    title = function() return tr('Elite Four - Fighting type') end,
    quote = function() return tr('We train every single day. Show me the strength of your team!') end,
  },
  agatha = {
    name = 'Agatha',
    art = 'images/agatha',
    artWidth = 205, artHeight = 412,
    color = '#4b2c66d0',
    title = function() return tr('Elite Four - Ghost type') end,
    quote = function() return tr('The shadows in this room are my friends. Do not lose sight of yours.') end,
  },
  lance = {
    name = 'Lance',
    art = 'images/lance',
    artWidth = 253, artHeight = 412,
    color = '#7a2030d0',
    title = function() return tr('Elite Four - Dragon type') end,
    quote = function() return tr('Only the best get this far. My dragons will decide if you go on.') end,
  },
  blue = {
    name = 'Blue',
    art = 'images/blue',
    artWidth = 182, artHeight = 412,
    color = '#24508ad0',
    title = function() return tr('League Champion') end,
    quote = function() return tr('You made it to the last room. Now show me what you learned on the way!') end,
  },
  -- Liga de Johto: el campeon tambien tiene escena de victoria (sin medalla)
  will = {
    name = 'Will',
    art = 'images/will',
    artWidth = 244, artHeight = 412,
    color = '#4a2c74d0',
    title = function() return tr('Johto Elite Four - Psychic type') end,
    quote = function() return tr('Every good show needs a twist. Can you guess mine?') end,
  },
  kogaj = {
    name = 'Koga',
    art = 'images/kogaj',
    artWidth = 224, artHeight = 412,
    color = '#4e3a62d0',
    title = function() return tr('Johto Elite Four - Poison type') end,
    quote = function() return tr('You will not hear the first strike. Nor the second.') end,
  },
  brunoj = {
    name = 'Bruno',
    art = 'images/brunoj',
    artWidth = 216, artHeight = 412,
    color = '#7a4326d0',
    title = function() return tr('Johto Elite Four - Fighting type') end,
    quote = function() return tr('I have broken every bag in this room waiting for you!') end,
  },
  karen = {
    name = 'Karen',
    art = 'images/karen',
    artWidth = 186, artHeight = 412,
    color = '#5c1c30d0',
    title = function() return tr('Johto Elite Four - Dark type') end,
    quote = function() return tr('The night is long, and it is on my side.') end,
  },
  lancej = {
    name = 'Lance',
    art = 'images/lancej',
    artWidth = 266, artHeight = 412,
    color = '#7a2030d0',
    title = function() return tr('Johto League Champion') end,
    quote = function() return tr('My dragons have been calling you for years. Show them they were right!') end,
    rematchWords = function() return tr('The dragons have gone quiet. You are the Johto Champion!') end,
  },
}

-- retrato grande del retador: solo los trajes propios (images/player_<nombre>.png y sus cuatro capas de color).
-- Los demas se ven con el muneco del mapa, como siempre
local PLAYER_ART_HEIGHT = 404
local PLAYER_ART = {
  [1970] = {name = 'azul', width = 176},
  [1971] = {name = 'chica', width = 184},
  [1982] = {name = 'explorador', width = 177},
  [1984] = {name = 'exploradora', width = 193},
  [2011] = {name = 'urbano', width = 169},
  [2012] = {name = 'urbanoa', width = 191},
  [1977] = {name = 'rescate', width = 172},
  [1978] = {name = 'rescatea', width = 189},
}

local WIN_SECONDS = 15

local scene = nil
local events = {}

local function child(id)
  return scene:recursiveGetChildById(id)
end

local function later(ms, callback)
  events[#events + 1] = scheduleEvent(function()
    if scene and scene:isVisible() then callback() end
  end, ms)
end

function hideScene()
  for _, event in ipairs(events) do removeEvent(event) end
  events = {}
  if scene then scene:hide() end
end

-- aparece poco a poco, "delay" ms despues
local function appear(widget, delay, duration)
  widget:setOpacity(0)
  later(delay, function() g_effects.fadeIn(widget, duration or 350) end)
end

-- entra deslizando desde la derecha
local function slideIn(widget, from, to, duration)
  local steps = math.max(1, math.floor(duration / 20))
  widget:setMarginRight(from)
  for i = 1, steps do
    later(i * 20, function()
      local t = i / steps
      local eased = 1 - (1 - t) * (1 - t) * (1 - t)
      widget:setMarginRight(math.floor(from + (to - from) * eased))
    end)
  end
end

local function split(text)
  local parts = {}
  for part in (text .. ','):gmatch('(.-),') do
    if part ~= '' then parts[#parts + 1] = part end
  end
  return parts
end

local function fillTeam(row, names, delay)
  row:destroyChildren()
  local count = math.min(#names, 6)
  row:setWidth(math.max(96, count * 96 + (count - 1) * 6))
  for i = 1, count do
    local member = g_ui.createWidget('GymSceneMember', row)
    local file = '/game_pokedex/artwork/' .. names[i]:gsub('^Shiny ', ''):lower() .. '.png'
    if g_resources.fileExists(file) then member:getChildById('art'):setImageSource(file) end
    member:getChildById('name'):setText(names[i])
    appear(member, delay + (i - 1) * 180)
  end
end

local function open(leader, page)
  hideScene()
  scene:show()
  scene:raise()
  scene:focus()
  child('vsPage'):setVisible(page == 'vs')
  child('winPage'):setVisible(page == 'win')
  child('rightBand'):setBackgroundColor(leader.color)
  -- el dibujo ocupa casi todo el alto de la ventana, sin deformarse
  local art = child('leaderArt')
  -- el lider mide lo que la franja (420), apoyado en su linea de abajo, para no empequenecer al retador
  local height = 412
  art:setImageSource(leader.art)
  art:setWidth(math.floor(height * leader.artWidth / leader.artHeight))
  art:setHeight(height)
  -- queda justo a la derecha de sus textos; en ventanas estrechas, pegado al borde
  local half = math.floor(scene:getWidth() / 2)
  local column = math.max(300, math.min(440, half - 90 - art:getWidth() - 70))
  local margin = math.max(40, half - 90 - column - 40 - art:getWidth())
  child('leaderName'):setWidth(column)
  child('winTitle'):setWidth(math.max(420, scene:getWidth() - art:getWidth() - margin))
  g_effects.fadeIn(scene, 250)
  appear(art, 150, 450)
  slideIn(art, -art:getWidth(), margin, 550)
end

-- pinta al retador; devuelve el widget que tiene que aparecer
local function showChallenger(player)
  local art, small, name = child('playerArt'), child('playerOutfit'), child('playerName')
  local half = math.floor(scene:getWidth() / 2)
  local outfit = player and player:getOutfit()
  local data = outfit and PLAYER_ART[outfit.type]
  art:setVisible(data ~= nil)
  small:setVisible(data == nil and outfit ~= nil)
  name:setMarginLeft(0)
  if not data then
    if outfit then setPortrait(small, outfit) end
    return small
  end
  -- en grande va a la izquierda, a la altura del lider, con el nombre y el equipo a su lado;
  -- si la ventana es estrecha (el equipo mide 606), pequeno y en el centro
  local big = half >= 613 + data.width + 20
  local height = big and PLAYER_ART_HEIGHT or 200
  local width = math.floor(data.width * height / PLAYER_ART_HEIGHT)
  art:setSize({ width = width, height = height })
  if big then
    name:setMarginLeft(half - 620)
    art:setMarginLeft(math.max(20, half - 613 - 40 - width))
    art:setMarginTop(8) -- los pies sobre la linea de abajo
  else
    art:setMarginLeft(math.floor((half - width) / 2))
    art:setMarginTop(-20)
  end
  art:setImageSource('images/player_' .. data.name)
  for i, part in ipairs({ 'head', 'body', 'legs', 'feet' }) do
    local layer = art:getChildById('layer' .. i)
    layer:setImageSource('images/player_' .. data.name .. '_' .. i)
    layer:setImageColor(getOutfitColor(outfit[part] or 0))
  end
  return art
end

local function showVersus(leader, seconds, leaderTeam, playerTeam)
  open(leader, 'vs')
  local player = g_game.getLocalPlayer()
  child('challenger'):setText('')
  child('playerName'):setText(player and player:getName() or '')
  local challenger = showChallenger(player)
  child('leaderName'):setText(leader.name:upper())
  child('leaderTitle'):setText(leader.title())
  child('leaderQuote'):setText(leader.quote())
  child('vs'):setText('VS')
  fillTeam(child('playerTeam'), playerTeam, 1500)
  fillTeam(child('leaderTeam'), leaderTeam, 1800)
  appear(child('playerName'), 300)
  appear(challenger, 450)
  appear(child('leaderName'), 650)
  appear(child('leaderTitle'), 850)
  appear(child('vs'), 1100, 250)
  appear(child('leaderQuote'), 2200)
  later(math.max(1000, seconds * 1000 - 350), function() g_effects.fadeOut(scene, 300) end)
  later(seconds * 1000, hideScene)
end

local function showVictory(leader, withBadge)
  open(leader, 'win')
  child('winTitle'):setText(tr('VICTORY!'))
  child('winWords'):setText(withBadge and leader.words() or leader.rematchWords())
  child('badgeGlow'):setVisible(withBadge)
  child('badge'):setVisible(withBadge)
  child('badgeName'):setVisible(withBadge)
  child('packRow'):setVisible(withBadge) -- cada medalla da un sobre (tcgpacks.lua)
  child('badge'):setImageSource((leader.art:gsub('images/', 'images/badge_')))
  child('badgeName'):setText(leader.badge())
  child('continueButton'):setText(tr('Continue'))
  child('continueButton').onClick = hideScene
  appear(child('winTitle'), 400, 500)
  appear(child('winWords'), 1000)
  if withBadge then
    appear(child('badgeGlow'), 1700, 600)
    appear(child('badge'), 1900, 600)
    appear(child('badgeName'), 2500)
    appear(child('packRow'), 2900)
  end
  appear(child('continueButton'), 3000)
  later(WIN_SECONDS * 1000, hideScene)
end

-- devuelve true si el mensaje era de una escena
function onGymScene(buffer)
  -- target|<id>: el servidor ha marcado al Pokemon del lider
  local targetId = tonumber(buffer:match('^target|(%d+)$'))
  if targetId then
    local creature = g_map.getCreatureById(targetId)
    -- el servidor ya le ataca; aqui solo se pinta el recuadro rojo (el cliente no deja atacar sin pulsar nada)
    if creature and g_game.getAttackingCreature() ~= creature then creature:showStaticSquare('#ff0000') end
    return true
  end
  local kind, id, rest = buffer:match('^(%a+)|(%a+)|?(.*)$')
  local leader = id and LEADERS[id]
  if kind ~= 'vs' and kind ~= 'win' then return false end
  if not leader or not scene then return true end
  if kind == 'vs' then
    local seconds, theirs, mine = rest:match('^(%d+)|([^|]*)|([^|]*)$')
    showVersus(leader, tonumber(seconds) or 5, split(theirs or ''), split(mine or ''))
  else
    showVictory(leader, rest == '1')
  end
  return true
end

function initScene()
  scene = g_ui.displayUI('gymscene')
  scene:setId('gymScene') -- la ventana de mision completada espera mientras este abierta (game_tasks)
  scene:hide()
  scene.onKeyDown = function(widget, keyCode)
    if keyCode == KeyEscape or keyCode == KeyEnter or keyCode == KeyReturn then
      hideScene()
      return true
    end
    return false
  end
  scene.onClick = hideScene
  connect(g_game, { onGameEnd = hideScene })
end

function terminateScene()
  disconnect(g_game, { onGameEnd = hideScene })
  hideScene()
  if scene then scene:destroy() scene = nil end
end
