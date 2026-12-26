-- Escenas del gimnasio. Las pide el servidor por el opcode 93 (data/lib/core/gymfight.lua):
--   vs|<lider>|<segundos>|<pokemon del lider,...>|<pokemon del retador,...>   antes del combate
--   win|<lider>|<1 si gana la medalla, 0 en la revancha>                      al ganar
-- Enter, Escape o un clic la cierran (la cuenta atras del combate la lleva el servidor y no cambia).

-- Cada lider nuevo se anade aqui, con su dibujo en images/ y el id de cliente de su medalla
local LEADERS = {
  brock = {
    name = 'Brock',
    art = 'images/brock',
    artWidth = 400, artHeight = 750,
    color = '#5a4127d0',
    badgeItem = 23775,
    title = function() return tr('Pewter City Gym Leader') end,
    quote = function() return tr('My defense is as hard as a rock. Show me what you can do!') end,
    words = function() return tr('I underestimated you. Take this badge as proof of your victory.') end,
    rematchWords = function() return tr('Good battle. You are still very strong.') end,
    badge = function() return tr('Boulder Badge') end,
  },
  misty = {
    name = 'Misty',
    art = 'images/misty',
    artWidth = 414, artHeight = 601,
    color = '#0f6d7ed0',
    badgeItem = 23774,
    title = function() return tr('Cerulean City Gym Leader') end,
    quote = function() return tr('My water team goes all out. Can you keep up?') end,
    words = function() return tr('Wow, you are really good. The Cascade Badge is yours!') end,
    rematchWords = function() return tr('Good battle. You are still very strong.') end,
    badge = function() return tr('Cascade Badge') end,
  },
  surge = {
    name = 'Lt. Surge',
    art = 'images/surge',
    artWidth = 362, artHeight = 750,
    color = '#7a6a1ed0',
    badgeItem = 23770,
    title = function() return tr('Vermilion City Gym Leader') end,
    quote = function() return tr('Electricity never sleeps, and neither does my team. Ready for a shock?') end,
    words = function() return tr('That was electric! The Thunder Badge is yours.') end,
    rematchWords = function() return tr('Good battle. You are still very strong.') end,
    badge = function() return tr('Thunder Badge') end,
  },
  erika = {
    name = 'Erika',
    art = 'images/erika',
    artWidth = 276, artHeight = 750,
    color = '#2f6b3ad0',
    badgeItem = 23769,
    title = function() return tr('Celadon City Gym Leader') end,
    quote = function() return tr('Flowers look delicate, but their roots run deep. Shall we begin?') end,
    words = function() return tr('A lovely battle. Please accept the Rainbow Badge.') end,
    rematchWords = function() return tr('Good battle. You are still very strong.') end,
    badge = function() return tr('Rainbow Badge') end,
  },
  koga = {
    name = 'Koga',
    art = 'images/koga',
    artWidth = 386, artHeight = 750,
    color = '#54306ed0',
    badgeItem = 23772,
    title = function() return tr('Fuchsia City Gym Leader') end,
    quote = function() return tr('You will not see my poison coming. Keep your guard up!') end,
    words = function() return tr('You saw through every trick. Take the Soul Badge.') end,
    rematchWords = function() return tr('Good battle. You are still very strong.') end,
    badge = function() return tr('Soul Badge') end,
  },
  sabrina = {
    name = 'Sabrina',
    art = 'images/sabrina',
    artWidth = 361, artHeight = 750,
    color = '#7a2f73d0',
    badgeItem = 23773,
    title = function() return tr('Saffron City Gym Leader') end,
    quote = function() return tr('I already saw how this battle ends. Prove me wrong.') end,
    words = function() return tr('You changed the future I saw. The Marsh Badge is yours.') end,
    rematchWords = function() return tr('Good battle. You are still very strong.') end,
    badge = function() return tr('Marsh Badge') end,
  },
  blaine = {
    name = 'Blaine',
    art = 'images/blaine',
    artWidth = 377, artHeight = 750,
    color = '#8a3216d0',
    badgeItem = 23768,
    title = function() return tr('Cinnabar Island Gym Leader') end,
    quote = function() return tr('Here is a riddle: what burns hotter than a volcano? My team!') end,
    words = function() return tr('You put out my flames! You earned the Volcano Badge.') end,
    rematchWords = function() return tr('Good battle. You are still very strong.') end,
    badge = function() return tr('Volcano Badge') end,
  },
  giovanni = {
    name = 'Giovanni',
    art = 'images/giovanni',
    artWidth = 343, artHeight = 750,
    color = '#4d3b28d0',
    badgeItem = 23771,
    title = function() return tr('Viridian City Gym Leader') end,
    quote = function() return tr('You have come far. Here, the ground itself is on my side.') end,
    words = function() return tr('An impressive battle. The Earth Badge is yours.') end,
    rematchWords = function() return tr('Good battle. You are still very strong.') end,
    badge = function() return tr('Earth Badge') end,
  },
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

local function showVersus(leader, seconds, leaderTeam, playerTeam)
  open(leader, 'vs')
  local player = g_game.getLocalPlayer()
  child('challenger'):setText('')
  child('playerName'):setText(player and player:getName() or '')
  if player then child('playerOutfit'):setOutfit(player:getOutfit()) end
  child('leaderName'):setText(leader.name:upper())
  child('leaderTitle'):setText(leader.title())
  child('leaderQuote'):setText(leader.quote())
  child('vs'):setText('VS')
  fillTeam(child('playerTeam'), playerTeam, 1500)
  fillTeam(child('leaderTeam'), leaderTeam, 1800)
  appear(child('playerName'), 300)
  appear(child('playerOutfit'), 450)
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
  child('badge'):setItemId(leader.badgeItem)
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
