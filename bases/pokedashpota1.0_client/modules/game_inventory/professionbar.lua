-- Casillas de la profesion en la barra de abajo, detras de MEDALLAS (servidor: lib/core/profrunes.lua).
-- El servidor manda por el opcode 95 "Profesion|habilidad:quedan:recarga;..." y aqui se pintan. No son
-- objetos. La tecla de cada casilla es un atajo de texto "pkdrune <n>" (N la primera vez, se cambia en Ctrl+K).

local OPCODE_PROFESSION_BAR = 95
local DEFAULT_KEYS = { 'N', 'M' }

-- los textos con % van con %% porque tr() usa string.format
local ABILITIES = {
  druid = 'Heal and Paralysis: nearby allies recover 25%% health and your targeted wild Pokemon is slowed for 6 s. Ready sooner against group legendaries.',
  shield = 'Invulnerability: your Pokemon takes no damage for 3 s. It also taunts group legendaries for 10 s.',
  strike = 'Strike: the wild Pokemon you are targeting loses 15%% of its health. Only 2%% on group legendaries.',
  haste = 'Haste: you and your Pokemon move faster for 10 s.',
  elixir = 'Shiny elixir: more shiny Pokemon near you for 10 min.',
}

local cells = {}
local tickEvent = nil

local function command(index)
  return 'pkdrune ' .. index
end

local function keyOf(index)
  local hk = modules.game_hotkeys
  local list = hk and hk.currentHotkeys
  if not list then return nil end
  for _, child in ipairs(list:getChildren()) do
    if child.keyCombo and child.value == command(index) then
      return child.keyCombo
    end
  end
  return nil
end

local function remaining(cell)
  return math.max(0, math.ceil((cell.readyAt - g_clock.millis()) / 1000))
end

local function updateCell(cell)
  local left = remaining(cell)
  local label = cell:recursiveGetChildById('cooldown')
  if left > 0 then
    label:setText(left > 90 and (math.ceil(left / 60) .. 'm') or tostring(left))
    label:show()
    cell:recursiveGetChildById('img'):setOpacity(0.35)
  else
    label:hide()
    cell:recursiveGetChildById('img'):setOpacity(1.0)
  end
  local key = keyOf(cell.index)
  local keyLabel = cell:recursiveGetChildById('key')
  keyLabel:setText(key or '')
  keyLabel:setVisible(key ~= nil)
end

local function tick()
  tickEvent = nil
  local waiting = false
  for _, cell in ipairs(cells) do
    updateCell(cell)
    waiting = waiting or remaining(cell) > 0
  end
  if #cells > 0 then
    tickEvent = scheduleEvent(tick, waiting and 250 or 1000)
  end
end

function clearProfessionBar()
  if tickEvent then removeEvent(tickEvent) tickEvent = nil end
  for _, cell in ipairs(cells) do
    cell:destroy()
  end
  cells = {}
end

function onProfessionBar(protocol, opcode, buffer)
  clearProfessionBar()
  if not inventoryWindow then return end
  local list = (buffer or ''):match('|(.*)$') or ''
  local anchor = inventoryWindow:recursiveGetChildById('professionMark')
  local at = anchor and inventoryWindow:getChildIndex(anchor)
  local index = 0
  for ability, left, total in list:gmatch('(%a+):(%d+):(%d+)') do
    index = index + 1
    local cell = g_ui.createWidget('ProfessionCell', inventoryWindow)
    if at then
      inventoryWindow:moveChildToIndex(cell, at + index - 1)
    end
    cell.index = index
    cell.readyAt = g_clock.millis() + tonumber(left) * 1000
    cell:recursiveGetChildById('img'):setImageSource('/images/bottombar/prof_' .. ability)
    local slot = cell
    cell:setTooltip(ABILITIES[ability] and tr(ABILITIES[ability]) or ability)
    cell.onClick = function() g_game.talk(command(slot.index)) end
    table.insert(cells, cell)
    local hk = modules.game_hotkeys
    if DEFAULT_KEYS[index] and hk and hk.hotkeysManagerLoaded and g_game.isOnline() then
      hk.addDefaultTextHotkey('profrune' .. index .. '_hotkey', DEFAULT_KEYS[index], command(index))
    end
  end
  tick()
end

function initProfessionBar()
  pcall(ProtocolGame.unregisterExtendedOpcode, OPCODE_PROFESSION_BAR)
  ProtocolGame.registerExtendedOpcode(OPCODE_PROFESSION_BAR, onProfessionBar)
  connect(g_game, { onGameEnd = clearProfessionBar })
end

function terminateProfessionBar()
  disconnect(g_game, { onGameEnd = clearProfessionBar })
  pcall(ProtocolGame.unregisterExtendedOpcode, OPCODE_PROFESSION_BAR)
  clearProfessionBar()
end
