-- Escena de una carta muy especial (full art, ilustracion especial o la primera de un legendario). Opcode 97:
--   reveal|numero|titulo|texto     los textos llegan ya en el idioma del jugador
-- La carta entra girando, va frenando hasta quedar de frente y estalla en brillos. Un clic la cierra.
local FRAME = 25
local CARD_W, CARD_H = 290, 399
local SPIN_TIME = 3200      -- lo que tarda en pararse
local SPINS = 6             -- vueltas enteras
local SHOW_TIME = 11000     -- en total, si nadie la cierra
local COLORS = { special = '#ff5fa2', art = '#b36bff', other = '#ffd54a' }

local queue = {}
local scene, sceneEvent = nil, nil
local startedAt, sparks, burst = 0, {}, false

local nextReveal

local function close()
  removeEvent(sceneEvent)
  sceneEvent = nil
  sparks, burst = {}, false
  if scene then scene:destroy() scene = nil end
  nextReveal()
end

local function image(n)
  for _, dir in ipairs({ 'high', 'low' }) do
    local path = string.format('/game_tcgcards/cards/%s/%03d.png', dir, n)
    if g_resources.fileExists(path) then return path end
  end
  return '/game_tcgcards/images/back'
end

local function addSpark(color, speed)
  local widget = g_ui.createWidget('CardRevealSpark', scene)
  widget:setImageColor(math.random(3) == 1 and '#ffffff' or color)
  local angle = math.random() * math.pi * 2
  local size = math.random(14, 34)
  widget:setSize({ width = size, height = size })
  sparks[#sparks + 1] = { widget = widget, dx = math.cos(angle), dy = math.sin(angle), from = 90 + math.random() * 90,
    speed = speed * (0.5 + math.random()), born = g_clock.millis(), life = 900 + math.random() * 900 }
end

local function moveSparks(now)
  for i = #sparks, 1, -1 do
    local s = sparks[i]
    local part = (now - s.born) / s.life
    if part >= 1 then
      s.widget:destroy()
      table.remove(sparks, i)
    else
      local distance = s.from + s.speed * (1 - (1 - part) * (1 - part))
      s.widget:setMarginLeft(math.floor(s.dx * distance))
      s.widget:setMarginTop(math.floor(s.dy * distance * 1.15) - 20)
      s.widget:setOpacity(math.min(1, (1 - part) * 1.6))
      s.widget:setRotation(part * 180)
    end
  end
end

local function tick()
  if not scene then return end
  local now = g_clock.millis()
  local time = now - startedAt
  if time > SHOW_TIME then return close() end
  local part = math.min(1, time / SPIN_TIME)
  local eased = 1 - (1 - part) ^ 3
  -- el ancho sigue al coseno del giro: con el coseno negativo se ve el dorso
  local cosine = math.cos(eased * SPINS * 2 * math.pi)
  local grow = 0.35 + 0.65 * math.min(1, part * 1.6)
  local bob = part >= 1 and math.sin((time - SPIN_TIME) / 500) * 5 or 0
  local card = scene:getChildById('card')
  card:setImageSource(cosine >= 0 and scene.front or '/game_tcgcards/images/back')
  card:setSize({ width = math.max(4, math.floor(CARD_W * grow * math.abs(cosine))), height = math.floor(CARD_H * grow) })
  card:setMarginTop(math.floor(-20 + bob))
  local rays, glow = scene:getChildById('rays'), scene:getChildById('glow')
  rays:setRotation(time / 45 % 360)
  rays:setOpacity(0.25 + 0.5 * eased)
  glow:setOpacity(0.55 + 0.25 * math.sin(time / 260))
  if part >= 1 and not burst then
    burst = true
    for _ = 1, 46 do addSpark(scene.color, 330) end
    for _, id in ipairs({ 'title', 'name', 'info' }) do
      scene:getChildById(id):show()
      g_effects.fadeIn(scene:getChildById(id), 350)
    end
  elseif math.random() < (part < 1 and 0.55 or 0.22) then
    addSpark(scene.color, 150)
  end
  moveSparks(now)
  sceneEvent = scheduleEvent(tick, FRAME)
end

nextReveal = function()
  if scene or #queue == 0 then return end
  local d = table.remove(queue, 1)
  scene = g_ui.createWidget('CardReveal', rootWidget)
  scene.front = image(d.n)
  scene.color = COLORS[d.kind]
  scene:getChildById('rays'):setImageColor(scene.color)
  scene:getChildById('glow'):setImageColor(scene.color)
  scene:getChildById('title'):setText(d.title)
  scene:getChildById('title'):setColor(scene.color)
  scene:getChildById('name'):setText(tcgCards[d.n].name)
  scene:getChildById('info'):setText(d.info)
  scene:raise()
  -- los primeros instantes no se cierra: quien esta luchando va haciendo clics
  scene.onMousePress = function() return true end
  scene.onMouseRelease = function()
    if g_clock.millis() - startedAt > SPIN_TIME then close() end
    return true
  end
  startedAt = g_clock.millis()
  g_effects.fadeIn(scene, 250)
  tick()
end

function onCardReveal(rest)
  local n, title, info = rest:match('^(%d+)|([^|]*)|(.*)$')
  n = tonumber(n)
  if not n or not tcgCards[n] then return end
  local rarity = (tcgCards[n].rarity or ''):lower():gsub('[\128-\255]', '')
  local kind = (rarity:find('especial') or rarity:find('special') or rarity:find('hiper') or rarity:find('hper') or rarity:find('hyper')) and 'special'
    or (rarity:find('ilustr') or rarity:find('illustr') or rarity:find('ultra')) and 'art' or 'other'
  queue[#queue + 1] = { n = n, title = title, info = info, kind = kind }
  nextReveal()
end

function clearCardReveal()
  queue = {}
  close()
end

function initCardReveal()
  g_ui.importStyle('cardreveal')
end
