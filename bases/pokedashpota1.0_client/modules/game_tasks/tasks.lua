-- Panel de Tareas (sustituye al quest log) y seguimiento de la tarea activa sobre el mapa.
-- El servidor manda todas las tareas por el opcode 90 (data/lib/core/progression.lua):
--   primera linea: cap|nivel|texto (nivel 0 = sin tope)
--   resto: indice|estado(1 activa, 2 hecha)|tipo|quien|titulo|texto|progreso|total|recompensa|mapa|icono
--   mapa (opcional): "x:y:z:texto;..." puntos para el boton "Ver en el mapa"; icono: Pokemon del marcador
-- El cliente solo muestra: no tiene que pedir nada al servidor.

local OPCODE_TASKS = 90

local KINDS = {
  talk = {text = tr('Talk'), color = '#1e88e5'},
  reach = {text = tr('Travel'), color = '#8e24aa'},
  catch = {text = tr('Catch'), color = '#e53935'},
  defeat = {text = tr('Defeat'), color = '#6d4c41'},
  badge = {text = tr('Gym'), color = '#f9a825'},
  duel = {text = tr('Cards'), color = '#00897b'},
  explore = {text = tr('Explore'), color = '#5e35b1'},
  chests = {text = tr('Explore'), color = '#5e35b1'},
}

window = nil
tasksButton = nil
tracker = nil

local tasks = {}
local capInfo = nil

local function child(id)
  return window:recursiveGetChildById(id)
end

local function trackerEnabled()
  return g_settings.get('tasksTracker') ~= 'false'
end

local function setProgress(widget, current, total)
  local fill = widget:getChildById('fill')
  local percent = total > 0 and math.min(1, current / total) or 0
  local width = math.floor(widget:getWidth() * percent)
  fill:setWidth(width)
  fill:setVisible(width > 0)
end

local function setChip(chip, text, color)
  chip:setText(text)
  chip:setWidth(chip:getTextSize().width + 18)
  chip:setImageColor(color)
end

local function split(text, sep)
  local parts = {}
  for part in (text .. sep):gmatch('(.-)' .. sep:gsub('%p', '%%%0')) do
    parts[#parts + 1] = part
  end
  return parts
end

local function mapIconFor(name)
  if not name or name == '' then return nil end
  local path = '/game_pokemonbar/bar_icon/' .. name:lower() .. '.png'
  if g_resources.fileExists(path) then return path end
  return nil
end

-- cada punto puede traer su propio Pokemon al final ("x:y:z:texto:Pokemon") para el icono del marcador
local function parseMapPoints(text)
  local points = {}
  for part in (text or ''):gmatch('[^;]+') do
    local x, y, z, label = part:match('^(%-?%d+):(%-?%d+):(%-?%d+):(.*)$')
    if x then
      local name, species = label:match('^([^:]*):(.*)$')
      points[#points + 1] = {x = tonumber(x), y = tonumber(y), z = tonumber(z), text = name or label,
        icon = mapIconFor(species)}
    end
  end
  return points
end

local closeDone

function showTaskOnMap(task)
  local minimap = modules.game_minimap
  if not task or #task.mapPoints == 0 or not minimap or not minimap.showPositions then return end
  hide()
  closeDone() -- si no, el aviso de mision completada se quedaba encima del mapa
  minimap.showPositions(task.mapPoints, task.title, mapIconFor(task.mapIcon))
end

-- ===================== Seguimiento sobre el mapa =====================
local createTracker

local function updateTracker()
  if not tracker then createTracker() end
  if not tracker then return end
  local active
  for _, task in ipairs(tasks) do
    if task.state == 1 and (not active or (active.optional and not task.optional)) then
      active = task
    end
  end
  if not active or not trackerEnabled() or not g_game.isOnline() then
    tracker:hide()
    return
  end
  local kind = KINDS[active.kind] or KINDS.talk
  tracker:getChildById('header'):setText(kind.text .. '  -  ' .. active.giver)
  tracker:getChildById('title'):setText(active.title)
  tracker:getChildById('progressLabel'):setText(active.progress .. '/' .. active.total)
  tracker:show()
  tracker:raise()
  setProgress(tracker:getChildById('progress'), active.progress, active.total)
end

createTracker = function()
  local mapPanel = modules.game_interface and modules.game_interface.getMapPanel and modules.game_interface.getMapPanel()
  if not mapPanel then return end
  tracker = g_ui.createWidget('TaskTracker', mapPanel)
  tracker:addAnchor(AnchorTop, 'parent', AnchorTop)
  tracker:addAnchor(AnchorLeft, 'parent', AnchorLeft)
  tracker:setMarginTop(8)
  tracker:setMarginLeft(8)
  -- el clic se queda en el recuadro: sin esto la pulsacion pasaba al mapa y el jugador andaba hasta ahi
  tracker.onMousePress = function(self, mousePos, mouseButton) return true end
  tracker.onMouseRelease = function(self, mousePos, mouseButton)
    if mouseButton == MouseLeftButton and self:containsPoint(mousePos) then
      show()
    end
    return true
  end
  tracker:setTooltip(tr('Click: open tasks'))
  tracker:hide()
end

-- ===================== Ventana =====================
-- La tarjeta crece con el texto (antes tenia altura fija y las descripciones largas se cortaban
-- y se montaban con la recompensa). Los alto se miden cuando el ancho ya se conoce.
local function fitCard(card, task)
  if card:isDestroyed() then return end
  local text, reward = card:getChildById('text'), card:getChildById('reward')
  text:setText(task.text)
  reward:setText(task.reward ~= '' and tr('Reward: %s', task.reward) or '')
  local textHeight = math.max(18, text:getTextSize().height + 4)
  local rewardHeight = math.max(18, reward:getTextSize().height + 2)
  text:setHeight(textHeight)
  reward:setHeight(rewardHeight)
  -- 66 de cabecera y titulo, 8 de separacion, recompensa (o boton del mapa) y 28 de la barra
  card:setHeight(66 + textHeight + 8 + math.max(rewardHeight + 6, 24) + 28)
end

local function render()
  local list = child('taskList')
  list:destroyChildren()

  -- activas primero, despues las hechas (la ultima hecha arriba)
  local ordered = {}
  for _, task in ipairs(tasks) do
    if task.state == 1 and not task.optional then ordered[#ordered + 1] = task end
  end
  for _, task in ipairs(tasks) do
    if task.state == 1 and task.optional then ordered[#ordered + 1] = task end
  end
  for i = #tasks, 1, -1 do
    if tasks[i].state == 2 then ordered[#ordered + 1] = tasks[i] end
  end

  for _, task in ipairs(ordered) do
    local card = g_ui.createWidget('TaskCard', list)
    local kind = KINDS[task.kind] or KINDS.talk
    local done = task.state == 2
    setChip(card:getChildById('kind'), kind.text, done and '#3a3f47' or kind.color)
    card:getChildById('giver'):setText(task.giver)
    local status = card:getChildById('status')
    status:setText(done and tr('Completed') or (task.optional and tr('Optional') or tr('In progress')))
    status:setColor(done and '#43a047' or (task.optional and '#8fa7ff' or '#f2c14e'))
    card:getChildById('title'):setText(task.title)
    card:getChildById('title'):setColor(done and '#8b95a5' or '#ffffff')
    card:getChildById('text'):setText(task.text)
    card:getChildById('reward'):setText(task.reward ~= '' and tr('Reward: %s', task.reward) or '')
    card:getChildById('progressLabel'):setText(task.progress .. '/' .. task.total)
    local mapButton = card:getChildById('mapButton')
    mapButton:setVisible(not done and #task.mapPoints > 0)
    mapButton.onClick = function() showTaskOnMap(task) end
    card:setBorderColor(done and '#2c3039' or kind.color)
    card:setOpacity(done and 0.7 or 1.0)
    -- el ancho de la barra se conoce despues del layout
    local bar = card:getChildById('progress')
    local current, total = task.progress, task.total
    scheduleEvent(function() if not bar:isDestroyed() then setProgress(bar, current, total) end end, 1)
    fitCard(card, task)
    scheduleEvent(function() fitCard(card, task) end, 10)
  end

  child('emptyLabel'):setVisible(#ordered == 0)

  local capChip = child('capChip')
  if capInfo and capInfo.level > 0 then
    setChip(capChip, tr('Max level %d', capInfo.level), '#c62828')
    capChip:setTooltip(capInfo.text)
    capChip:show()
  else
    capChip:hide()
  end
end

function onTasksOpcode(protocol, opcode, buffer)
  tasks = {}
  capInfo = nil
  for _, line in ipairs(split(buffer or '', '\n')) do
    local f = split(line, '|')
    if f[1] == 'cap' then
      capInfo = {level = tonumber(f[2]) or 0, text = f[3] or ''}
    elseif #f >= 9 then
      tasks[#tasks + 1] = {
        index = tonumber(f[1]) or 0, state = tonumber(f[2]) or 1, kind = f[3], giver = f[4],
        title = f[5], text = f[6], progress = tonumber(f[7]) or 0, total = tonumber(f[8]) or 1, reward = f[9],
        mapPoints = parseMapPoints(f[10]), mapIcon = f[11] or '', optional = f[12] == '1',
      }
    end
  end
  if tasksButton then tasksButton:show() end
  if window:isVisible() then render() end
  updateTracker()
  -- las marcas de las tareas activas salen siempre en el mapa, sin tener que darle a "Ver en el mapa"
  local minimap = modules.game_minimap
  if minimap and minimap.setTaskMarkers then
    local list = {}
    for _, task in ipairs(tasks) do
      if task.state == 1 and #task.mapPoints > 0 then
        list[#list + 1] = { points = task.mapPoints, title = task.title, icon = mapIconFor(task.mapIcon) }
      end
    end
    minimap.setTaskMarkers(list)
  end
end

function show()
  if not g_game.isOnline() then return end
  render()
  window:show()
  window:raise()
  window:focus()
  tasksButton:setOn(true)
end

function hide()
  window:hide()
  tasksButton:setOn(false)
end

function toggle()
  if window:isVisible() then hide() else show() end
end

-- ===================== Mision completada (opcode 92) =====================
-- El servidor (progressionSendTaskDone) manda: titulo|recompensa|tipo|quien|titulo|texto|aspecto|mapa
-- de la mision hecha y la siguiente. Si llegan varias seguidas se ensenan en cola.
local OPCODE_TASK_DONE = 92
local doneWindow = nil -- la que se esta ensenando: la normal o la de campeon
local taskWindow, championWindow = nil, nil
local doneQueue = {}
local fadeEvent = nil

-- la ventana de mision completada no se monta encima de otras (intro de Oak, aspecto, dialogos de NPC):
-- espera a que se cierren y, si una se abre despues, se aparta
local BLOCKING_WINDOWS = {'introOverlay', 'outfitWindow', 'modalDialog', 'gymScene', 'tcgDuelWindow'}
local doneWatchEvent = nil
local doneSuspended = false

local function otherWindowOpen()
  for _, id in ipairs(BLOCKING_WINDOWS) do
    local widget = rootWidget:recursiveGetChildById(id)
    if widget and widget:isVisible() then return true end
  end
  return false
end

local function watchDoneWindow()
  doneWatchEvent = nil
  if not g_game.isOnline() then return end
  local visible = doneWindow and doneWindow:isVisible()
  if otherWindowOpen() then
    if visible then
      doneWindow:hide()
      doneSuspended = true
    end
  elseif doneSuspended then
    doneSuspended = false
    doneWindow:show()
    doneWindow:raise()
    doneWindow:focus()
  elseif not visible and #doneQueue > 0 then
    showNextDone()
  end
  if #doneQueue > 0 or doneSuspended or (doneWindow and doneWindow:isVisible()) then
    doneWatchEvent = scheduleEvent(watchDoneWindow, 300)
  end
end

local function stopDoneWatch()
  if doneWatchEvent then removeEvent(doneWatchEvent) doneWatchEvent = nil end
  doneSuspended = false
end

closeDone = function()
  doneQueue = {}
  stopDoneWatch()
  if doneWindow then doneWindow:hide() end
end

local function fadeIn(widget)
  if fadeEvent then removeEvent(fadeEvent) fadeEvent = nil end
  local step = 0
  local function tick()
    step = step + 1
    widget:setOpacity(math.min(1, step / 8))
    if step < 8 then fadeEvent = scheduleEvent(tick, 25) else fadeEvent = nil end
  end
  widget:setOpacity(0)
  tick()
end

local function activeTask()
  local found
  for _, task in ipairs(tasks) do
    if task.state == 1 and (not found or (found.optional and not task.optional)) then
      found = task
    end
  end
  return found
end

local function createDoneWindow()
  local doneWindow = g_ui.createWidget('TaskDoneWindow', rootWidget)
  doneWindow:hide()
  doneWindow:getChildById('continueButton').onClick = function() showNextDone() end
  doneWindow:getChildById('mapButton').onClick = function()
    doneQueue = {}
    stopDoneWatch()
    doneWindow:hide()
    local task = activeTask()
    if task then showTaskOnMap(task) end
  end
  doneWindow.onKeyPress = function(widget, keyCode)
    if keyCode == KeyEscape or keyCode == KeyEnter then
      showNextDone()
      return true
    end
    return false
  end
  return doneWindow
end

-- Mision completada de la Liga: trofeo y cada premio en su tarjeta
local function createChampionWindow()
  local w = g_ui.createWidget('TaskChampionWindow', rootWidget)
  w:hide()
  w:getChildById('continueButton').onClick = function() showNextDone() end
  w.onKeyPress = function(widget, keyCode)
    if keyCode == KeyEscape or keyCode == KeyEnter then
      showNextDone()
      return true
    end
    return false
  end
  return w
end

local function fillCard(card, big, small, image)
  card:getChildById('big'):setText(big)
  card:getChildById('small'):setText(small)
  local icon = card:getChildById('icon')
  if image then
    icon:setImageSource('/game_tasks/images/' .. image)
    card:getChildById('word'):hide()
  else
    icon:hide()
    card:getChildById('word'):setText('EXP')
  end
end

-- champion: "gold;experiencia;runas;gold semanal"
local function showChampion(d)
  if not championWindow then championWindow = createChampionWindow() end
  doneWindow = championWindow
  local w = championWindow
  local prize = split(d.champion, ';')
  local runes = tonumber(prize[3]) or 0
  w:getChildById('championHeader'):setText(tr('POKEMON LEAGUE CHAMPION!'))
  w:getChildById('championSubtitle'):setText(tr('Mission complete: %s', d.title))
  w:getChildById('championText'):setText(tr('You have beaten the Elite Four and the Champion.'))
  w:getChildById('championFame'):setText(tr('Your name is now written in the Hall of Fame.'))
  w:getChildById('prizeHeader'):setText(tr('CHAMPION PRIZE'))
  local cards = w:getChildById('cards')
  fillCard(cards:getChildById('trophyCard'), tr('Trophy'), tr('Indigo League'), 'champion_cup')
  fillCard(cards:getChildById('goldCard'), prize[1] or '', 'gold', 'champion_gold')
  fillCard(cards:getChildById('expCard'), prize[2] or '', tr('experience'), nil)
  fillCard(cards:getChildById('runeCard'), tr('%s runes', runes), tr('%s fragments + %s blank', runes * 10, runes), 'champion_rune')
  w:getChildById('weeklyText'):setText(tr('Every week you win again: %s gold, experience and %s runes.', prize[4] or '', runes))
  w:getChildById('continueButton'):setText(#doneQueue > 0 and tr('Next') or tr('Continue'))
  w:show()
  w:raise()
  w:focus()
  fadeIn(w)
end

local DONE_HEIGHT = 372
local DONE_REWARD_HEIGHT = 34

local function fitDoneWindow()
  if doneWindow ~= taskWindow or not doneWindow or doneWindow:isDestroyed() then return end
  local reward = doneWindow:getChildById('doneReward')
  local more = reward:getTextSize().height + 4 - reward:getHeight()
  if more > 0 then
    reward:setHeight(reward:getHeight() + more)
    doneWindow:setHeight(doneWindow:getHeight() + more)
  end
  local text = doneWindow:getChildById('nextText')
  if not text:isVisible() then return end
  local missing = text:getTextSize().height + 6 - text:getHeight()
  if missing > 0 then
    doneWindow:setHeight(doneWindow:getHeight() + missing)
  end
  -- la tarea opcional tambien entera
  local optional = doneWindow:getChildById('nextOptional')
  if optional:isVisible() then
    local extra = optional:getTextSize().height + 4 - optional:getHeight()
    if extra > 0 then
      optional:setHeight(optional:getHeight() + extra)
      doneWindow:setHeight(doneWindow:getHeight() + extra)
    end
  end
end

function showNextDone()
  local d = table.remove(doneQueue, 1)
  if not d then
    if doneWindow then doneWindow:hide() end
    return
  end
  if doneWindow then doneWindow:hide() end
  if d.champion ~= '' then
    showChampion(d)
    return
  end
  -- al ganar una medalla sin hacer antes las misiones previas se completan varias de golpe: van en una sola
  -- ventana, con la ultima (que es la que dice que toca ahora) y las demas debajo de la recompensa
  local also = {}
  while #doneQueue > 0 and doneQueue[1].champion == '' do
    also[#also + 1] = d
    d = table.remove(doneQueue, 1)
  end
  if not taskWindow then taskWindow = createDoneWindow() end
  doneWindow = taskWindow
  local w = taskWindow
  w:getChildById('doneHeader'):setText(tr('MISSION COMPLETE!'))
  w:getChildById('doneTitle'):setText(d.title)
  local rewards = {}
  if d.reward ~= '' then rewards[1] = tr('Reward: %s', d.reward) end
  for _, task in ipairs(also) do
    rewards[#rewards + 1] = tr('Also completed: %s', task.title) .. (task.reward ~= '' and ' (' .. task.reward .. ')' or '')
  end
  w:getChildById('doneReward'):setText(table.concat(rewards, '\n'))
  w:getChildById('doneReward'):setHeight(DONE_REWARD_HEIGHT)
  local hasNext = d.nextTitle ~= ''
  w:getChildById('nextOptional'):hide()
  for _, id in ipairs({'separator', 'nextHeader', 'giverBox', 'nextKind', 'nextGiver', 'nextTitle', 'nextText'}) do
    w:getChildById(id):setVisible(hasNext)
  end
  w:getChildById('mapButton'):setVisible(hasNext and d.hasMap)
  if hasNext then
    w:getChildById('nextHeader'):setText(tr('NEXT MISSION'))
    local kind = KINDS[d.kind] or KINDS.talk
    setChip(w:getChildById('nextKind'), kind.text, kind.color)
    w:getChildById('nextGiver'):setText(d.giver)
    w:getChildById('nextTitle'):setText(d.nextTitle)
    w:getChildById('nextText'):setText(d.nextText)
    local optionalLabel = w:getChildById('nextOptional')
    optionalLabel:setText(d.optional ~= '' and tr('Optional - %s', d.optional) or '')
    optionalLabel:setVisible(d.optional ~= '')
    optionalLabel:setHeight(30)
    local giver = w:recursiveGetChildById('giver')
    if d.look ~= '' then
      local look = split(d.look, ',')
      setPortrait(giver, { type = tonumber(look[1]) or 0, head = tonumber(look[2]) or 0, body = tonumber(look[3]) or 0,
        legs = tonumber(look[4]) or 0, feet = tonumber(look[5]) or 0 })
    else
      w:getChildById('giverBox'):hide()
    end
  end
  w:getChildById('continueButton'):setText(#doneQueue > 0 and tr('Next') or tr('Continue'))
  w:setHeight(DONE_HEIGHT)
  w:show()
  w:raise()
  w:focus()
  fadeIn(w)
  scheduleEvent(fitDoneWindow, 10)
end

function onTaskDoneOpcode(protocol, opcode, buffer)
  local f = split(buffer or '', '|')
  table.insert(doneQueue, { title = f[1] or '', reward = f[2] or '', kind = f[3] or '', giver = f[4] or '',
    nextTitle = f[5] or '', nextText = f[6] or '', look = f[7] or '', hasMap = f[8] == '1', optional = f[9] or '', champion = f[10] or '' })
  -- un momento de margen: el dialogo del NPC puede llegar justo despues
  if not doneWatchEvent then
    doneWatchEvent = scheduleEvent(watchDoneWindow, 500)
  end
end

function onGameEnd()
  hide()
  tasks = {}
  capInfo = nil
  if tracker then tracker:hide() end
  doneQueue = {}
  stopDoneWatch()
  if doneWindow then doneWindow:hide() end
end

function init()
  window = g_ui.displayUI('tasks')
  window:hide()

  tasksButton = modules.client_topmenu.addRightGameToggleButton('tasksButton', tr('Tasks'),
    '/images/topmenu/questlog', toggle)
  tasksButton:setOn(false)

  local check = child('trackerCheck')
  check:setChecked(trackerEnabled())
  check.onCheckChange = function(widget, checked)
    g_settings.set('tasksTracker', checked and 'true' or 'false')
    updateTracker()
  end

  createTracker()
  ProtocolGame.registerExtendedOpcode(OPCODE_TASKS, onTasksOpcode)
  ProtocolGame.registerExtendedOpcode(OPCODE_TASK_DONE, onTaskDoneOpcode)
  connect(g_game, { onGameEnd = onGameEnd })
end

function terminate()
  ProtocolGame.unregisterExtendedOpcode(OPCODE_TASKS)
  ProtocolGame.unregisterExtendedOpcode(OPCODE_TASK_DONE)
  if fadeEvent then removeEvent(fadeEvent) fadeEvent = nil end
  stopDoneWatch()
  if taskWindow then taskWindow:destroy() taskWindow = nil end
  if championWindow then championWindow:destroy() championWindow = nil end
  doneWindow = nil
  disconnect(g_game, { onGameEnd = onGameEnd })
  if tracker then tracker:destroy() tracker = nil end
  window:destroy()
  tasksButton:destroy()
end
