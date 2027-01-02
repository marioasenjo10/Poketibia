-- Ambiente sobre el mapa: hojas que caen de dia donde hay arboles, luciernagas de noche, nieve en las zonas nevadas
-- niebla en las cuevas, y agua azul con burbujas en el fondo del mar. Es solo dibujo: no bloquea clics ni cambia nada del juego.
-- El momento del dia lo manda el servidor por el opcode 96 (data/lib/core/luzdia.lua). Se apaga en Opciones > Graficos.

local OPCODE_DAYLIGHT = 96
local TICK = 40            -- ms entre pasos
local LOOK = 700           -- ms entre comprobaciones de donde esta el jugador
local CAVE_LIGHT = 0.72    -- en las cuevas se ve al menos esto, aunque el ambiente de luz este bajo
local FOG = 512            -- lado del dibujo de niebla

local function set(list)
  local out = {}
  for _, id in ipairs(list) do out[id] = true end
  return out
end
local LEAF_TREES = set({957, 3615, 3616, 3617, 3618, 3619, 3620, 3621, 3622, 3625, 3626, 3636, 3744, 5155, 5156, 7024})
local PINES = set({3614})
local SNOW = set({3608, 3609, 7020, 7021, 7022, 7023})

-- el fondo del mar: la ciudad sumergida entera, y cualquier otro sitio con bastante suelo de fondo marino alrededor
local SEA_FLOOR = set({5405, 5406, 5407, 5408, 5409, 9291})
local SEA_CITY = { 888, 969, 1015, 1050, 8 } -- {x1, y1, x2, y2, z}
local SEA_LIGHT = 0.9
local SEA_TINT = '#1668a8'
local SEA_TINT_LEVEL = 0.34

local KINDS = {
  bubble = { count = 26, size = 16, frames = 1, fall = -42, drift = 0, sway = 7 },
  leaf  = { count = 11, size = 14, show = 20, frames = 8, fall = 26, drift = -16, sway = 16 },
  snow  = { count = 60, size = 16, show = 11, frames = 2, fall = 46, drift = -9,  sway = 9 },
  fly   = { count = 14, size = 18, frames = 1, fall = 0,  drift = 0,   sway = 26 },
}

local layer, fogs = nil, {}
local water, waterLevel, waterWanted = nil, 0, 0
local bits = {}
local kind, moment, fogLevel, fogWanted = nil, 'dia', 0, 0
local tickEvent, lookEvent, optionLast = nil, nil, nil
local lastPos, slideX, slideY, fogX, fogY = nil, 0, 0, 0, 0
local clock = 0

local function mapPanel()
  return modules.game_interface and modules.game_interface.getMapPanel and modules.game_interface.getMapPanel()
end

local function clearBits()
  for _, bit in ipairs(bits) do bit.widget:destroy() end
  bits = {}
end

local function restart(bit, everywhere)
  local w, h = layer:getWidth(), layer:getHeight()
  bit.x = math.random(0, math.max(1, w))
  bit.y = everywhere and math.random(0, math.max(1, h)) or -20
  if kind == 'bubble' then
    if not everywhere then bit.y = h + 20 end
  elseif not everywhere and math.random() < 0.35 then
    bit.x, bit.y = w + 10, math.random(0, math.max(1, h))
  end
  bit.phase = math.random() * 6.28
  bit.speed = 0.7 + math.random() * 0.6
  bit.age, bit.life = 0, 5 + math.random() * 7
end

local function setKind(name)
  if name == kind then return end
  kind = name
  clearBits()
  if not name then return end
  local info = KINDS[name]
  for i = 1, info.count do
    local widget = g_ui.createWidget('UIWidget', layer)
    widget:setPhantom(true)
    widget:setFocusable(false)
    widget:setSize({ width = info.show or info.size, height = info.show or info.size })
    widget:setImageSource('/game_ambience/images/' .. name)
    widget:addAnchor(AnchorTop, 'parent', AnchorTop)
    widget:addAnchor(AnchorLeft, 'parent', AnchorLeft)
    local bit = { widget = widget, frame = -1, seed = i }
    if name == 'snow' then
      local side = info.show - (i % 3) * 3 -- copos de tres tamanos
      widget:setSize({ width = side, height = side })
      widget:setImageClip({ x = (i % 2) * info.size, y = 0, width = info.size, height = info.size })
    end
    if name == 'bubble' then
      local side = 5 + (i % 4) * 3 -- burbujas de cuatro tamanos
      widget:setSize({ width = side, height = side })
    end
    restart(bit, true)
    bits[i] = bit
  end
end

-- el cliente deja las cuevas casi a oscuras: aqui solo un poco, que hay que jugar en ellas
local caveLight = nil
local function setCaveLight(cave) -- false, o la luz minima
  if cave == caveLight or not modules.client_options then return end
  caveLight = cave
  local user = (modules.client_options.getOption('ambientLight') or 25) / 100
  mapPanel():setMinimumAmbientLight(cave and math.max(user, cave) or user)
end

-- edificios que en el mapa no tienen tejado encima: {x1, y1, x2, y2, z}
local INDOORS = {
  { 184, 1066, 268, 1082, 7 }, -- Liga Pokemon: entrada y salas
}

local function underRoof(pos)
  for _, area in ipairs(INDOORS) do
    if pos.z == area[5] and pos.x >= area[1] and pos.x <= area[3] and pos.y >= area[2] and pos.y <= area[4] then return true end
  end
  local ok, covered = pcall(function() return g_map.isCovered(pos, 0) end)
  return ok and covered
end

local function underSea(pos)
  if pos.z <= 7 then return false end
  if pos.z == SEA_CITY[5] and pos.x >= SEA_CITY[1] and pos.x <= SEA_CITY[3] and pos.y >= SEA_CITY[2] and pos.y <= SEA_CITY[4] then return true end
  local found = 0
  for dx = -4, 4, 2 do
    for dy = -4, 4, 2 do
      local tile = g_map.getTile({ x = pos.x + dx, y = pos.y + dy, z = pos.z })
      local ground = tile and tile:getGround()
      if ground and SEA_FLOOR[ground:getId()] then found = found + 1 end
    end
  end
  return found >= 8
end

-- que toca donde esta el jugador
local function look()
  lookEvent = scheduleEvent(look, LOOK)
  local player = g_game.getLocalPlayer()
  local pos = player and player:getPosition()
  if not layer or not pos then return end
  local sea = underSea(pos)
  setCaveLight(pos.z > 7 and (sea and SEA_LIGHT or CAVE_LIGHT))
  if modules.client_options and modules.client_options.getOption('ambience') == false then
    setKind(nil)
    fogWanted, waterWanted = 0, 0
    return
  end
  fogWanted = pos.z > 7 and (sea and 0.45 or 1) or 0
  waterWanted = sea and 1 or 0
  if sea then return setKind('bubble') end
  if pos.z > 7 or underRoof(pos) then
    return setKind(nil)
  end
  local leaves, pines, snow = 0, 0, 0
  for dx = -7, 7 do
    for dy = -5, 5 do
      local tile = g_map.getTile({ x = pos.x + dx, y = pos.y + dy, z = pos.z })
      if tile then
        for _, item in ipairs(tile:getItems()) do
          local id = item:getId()
          if LEAF_TREES[id] then leaves = leaves + 1
          elseif PINES[id] then pines = pines + 1
          elseif SNOW[id] then snow = snow + 1 end
        end
      end
    end
  end
  if snow >= 2 then
    setKind('snow')
  elseif moment == 'noche' then
    setKind(leaves + pines >= 2 and 'fly' or nil)
  else
    setKind(leaves >= 2 and 'leaf' or nil)
  end
end

local function moveBits(dt, stepX, stepY)
  local info = KINDS[kind]
  local w, h = layer:getWidth(), layer:getHeight()
  for _, bit in ipairs(bits) do
    bit.age = bit.age + dt
    local t = bit.age * bit.speed
    bit.x = bit.x + info.drift * bit.speed * dt + stepX
    bit.y = bit.y + info.fall * bit.speed * dt + stepY
    local x, y = bit.x + math.sin(t * 1.7 + bit.phase) * info.sway, bit.y
    local alpha = 0.9
    if kind == 'fly' then
      y = y + math.cos(t * 1.1 + bit.phase * 2) * info.sway * 0.7
      local left = math.min(bit.age, bit.life - bit.age)
      alpha = math.max(0, math.min(1, left)) * (0.35 + 0.65 * math.abs(math.sin(t * 1.3 + bit.phase)))
      if bit.age >= bit.life then restart(bit, true) end
    elseif kind == 'leaf' then
      local frame = math.floor(t * 5 + bit.phase * 3) % info.frames
      if frame ~= bit.frame then
        bit.frame = frame
        bit.widget:setImageClip({ x = frame * info.size, y = (bit.seed % 3) * info.size, width = info.size, height = info.size })
      end
    end
    if kind == 'bubble' then
      alpha = 0.75
      if bit.y < -20 then restart(bit, false) elseif bit.y > h + 60 or bit.x < -40 or bit.x > w + 60 then restart(bit, true) end
    elseif bit.x < -40 or bit.y > h + 30 then
      restart(bit, false)
    elseif bit.x > w + 60 or bit.y < -60 then
      restart(bit, true)
    end
    bit.widget:setMarginLeft(math.floor(x))
    bit.widget:setMarginTop(math.floor(y))
    bit.widget:setOpacity(alpha)
  end
end

local function moveFog(dt, stepX, stepY)
  if fogLevel ~= fogWanted then
    local step = dt * 0.8
    fogLevel = fogLevel < fogWanted and math.min(fogWanted, fogLevel + step) or math.max(fogWanted, fogLevel - step)
  end
  local show = fogLevel > 0
  if show then fogX, fogY = fogX + stepX, fogY + stepY end
  for i, fog in ipairs(fogs) do
    if fog:isVisible() ~= show then fog:setVisible(show) end
    if show then
      local w, h = layer:getWidth() + FOG, layer:getHeight() + FOG
      if fog:getWidth() ~= w or fog:getHeight() ~= h then fog:setSize({ width = w, height = h }) end
      local way = i == 1 and 1 or -0.6
      fog:setMarginLeft(math.floor((fogX + clock * 11 * way) % FOG) - FOG)
      fog:setMarginTop(math.floor((fogY + clock * 4 * way + i * 170) % FOG) - FOG)
      fog:setOpacity(fogLevel * (i == 1 and 0.55 or 0.4))
    end
  end
end

local function tick()
  tickEvent = scheduleEvent(tick, TICK)
  if not layer then return end
  local dt = TICK / 1000
  clock = clock + dt
  -- al andar, lo que flota se queda atras con el suelo
  local player = g_game.getLocalPlayer()
  local pos = player and player:getPosition()
  if pos and lastPos and (pos.x ~= lastPos.x or pos.y ~= lastPos.y) then
    local dx, dy = pos.x - lastPos.x, pos.y - lastPos.y
    if math.abs(dx) <= 2 and math.abs(dy) <= 2 then
      local size = layer:getHeight() / 11
      slideX, slideY = slideX - dx * size, slideY - dy * size
    end
  end
  lastPos = pos
  local stepX, stepY = slideX * 0.2, slideY * 0.2
  slideX, slideY = slideX - stepX, slideY - stepY
  if waterLevel ~= waterWanted then
    waterLevel = waterLevel < waterWanted and math.min(waterWanted, waterLevel + dt) or math.max(waterWanted, waterLevel - dt)
    water:setVisible(waterLevel > 0)
  end
  if waterLevel > 0 then water:setOpacity(waterLevel * (SEA_TINT_LEVEL + 0.03 * math.sin(clock * 0.9))) end
  if kind then moveBits(dt, stepX, stepY) end
  if fogLevel > 0 or fogWanted > 0 then moveFog(dt, stepX, stepY) end
end

local function stop()
  removeEvent(tickEvent)
  removeEvent(lookEvent)
  tickEvent, lookEvent = nil, nil
  clearBits()
  caveLight = nil
  kind, lastPos, fogLevel, fogWanted, slideX, slideY = nil, nil, 0, 0, 0, 0
  waterLevel, waterWanted = 0, 0
  if layer then layer:destroy() end
  layer, water, fogs = nil, nil, {}
end

local function start()
  stop()
  local panel = mapPanel()
  if not panel then return end
  layer = g_ui.createWidget('UIWidget', panel)
  layer:setId('ambienceLayer')
  layer:setPhantom(true)
  layer:setFocusable(false)
  layer:setClipping(true)
  layer:fill('parent')
  layer:lower() -- por debajo de las ventanas y los botones que van sobre el mapa
  water = g_ui.createWidget('UIWidget', layer)
  water:setPhantom(true)
  water:setFocusable(false)
  water:setBackgroundColor(SEA_TINT)
  water:fill('parent')
  water:hide()
  for i = 1, 2 do
    local fog = g_ui.createWidget('UIWidget', layer)
    fog:setPhantom(true)
    fog:setFocusable(false)
    fog:setImageSource('/game_ambience/images/fog')
    fog:setImageRepeated(true)
    fog:addAnchor(AnchorTop, 'parent', AnchorTop)
    fog:addAnchor(AnchorLeft, 'parent', AnchorLeft)
    fog:hide()
    fogs[i] = fog
  end
  look()
  tick()
end

local function onDayLight(protocol, opcode, buffer)
  moment = buffer
end

function init()
  ProtocolGame.registerExtendedOpcode(OPCODE_DAYLIGHT, onDayLight)
  connect(g_game, { onGameStart = start, onGameEnd = stop })
  if g_game.isOnline() then start() end
end

function terminate()
  ProtocolGame.unregisterExtendedOpcode(OPCODE_DAYLIGHT)
  disconnect(g_game, { onGameStart = start, onGameEnd = stop })
  stop()
end
