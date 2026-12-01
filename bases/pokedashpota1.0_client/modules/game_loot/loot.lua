-- Botin: la bolsa del autoloot (servidor: data/lib/core/lootbag.lua).
-- Se pide con la talkaction "pkdloot ..." y el servidor contesta por el opcode 94: primera linea "tipo|...",
-- despues una fila por linea.
-- OJO: g_game.talk solo funciona dentro de un click o una tecla: todo se pide desde el propio gesto.

local OPCODE_LOOT_BAG = 94

window = nil
local button = nil
local badge = nil
local page, pages, distinct = 1, 1, 0
local search = ''
local rows = {}
local selectedId = nil
local autoloot = true
local waitingToOpen = false
local unseen = 0 -- recogido desde la ultima vez que se abrio

local function child(id)
  return window:recursiveGetChildById(id)
end

local function split(text, sep)
  local parts = {}
  for part in (text .. sep):gmatch('(.-)' .. sep:gsub('%p', '%%%0')) do
    parts[#parts + 1] = part
  end
  return parts
end

-- 15320 -> "15.320"; de un millon en adelante, abreviado para que quepa en la casilla
local function thousands(number)
  local text = tostring(math.floor(number))
  local out = text:reverse():gsub('(%d%d%d)', '%1.'):reverse()
  return (out:gsub('^%.', ''))
end

local function short(number)
  if number >= 1000000 then
    return string.format('%.1fM', math.floor(number / 100000) / 10)
  end
  return thousands(number)
end

local function pretty(name)
  return (name:gsub("(%a)([%w']*)", function(a, b) return a:upper() .. b end))
end

-- los orbes de evolucion se ven como en la mochila: el holograma de su shiny y el orbe pequeno en una esquina.
-- El shiny lo dice el nombre del objeto ("orbe de Shiny X").
local function orbTarget(name)
  return name:match('^orbe de (Shiny .+)$')
end

local function hologramPath(name)
  local path = '/game_containers/holograms/' .. name:lower() .. '.png'
  if g_resources.fileExists(path) then return path end
  return nil
end

local function title(row)
  local target = orbTarget(row.name)
  return target and tr('Evolution orb: %s', target) or pretty(row.name)
end

local function request(text)
  if g_game.isOnline() then
    g_game.talk('pkdloot ' .. text)
  end
end

local function suffix()
  return search ~= '' and (' ' .. search) or ''
end

local function setStatus(text, ok)
  local label = child('status')
  label:setText(text or '')
  if ok == nil then
    label:setColor('#8b95a5')
  else
    label:setColor(ok and '#6fdc8c' or '#ff7b72')
  end
end

local function showBadge()
  if not badge then return end
  badge:setVisible(unseen > 0)
  badge:setText('+' .. (unseen > 999 and '999+' or unseen))
  button:setTooltip(tr('Loot bag') .. (unseen > 0 and (' (+' .. thousands(unseen) .. ')') or ''))
end

local function selectedRow()
  for _, row in ipairs(rows) do
    if row.id == selectedId then return row end
  end
  return nil
end

local function renderSelection()
  local row = selectedRow()
  child('selected'):setText(row and (title(row) .. '  x' .. thousands(row.count)) or tr('Select an item'))
  child('takeButton'):setEnabled(row ~= nil)
  child('takeAllButton'):setEnabled(row ~= nil)
  for _, cell in ipairs(child('grid'):getChildren()) do
    cell:setOn(cell.lootId ~= nil and cell.lootId == selectedId)
  end
end

local function render()
  local grid = child('grid')
  grid:destroyChildren()
  for _, row in ipairs(rows) do
    local cell = g_ui.createWidget('LootCell', grid)
    cell.lootId = row.id
    local target = orbTarget(row.name)
    local hologram = target and hologramPath(target)
    if hologram then
      cell:getChildById('item'):setVisible(false)
      local art = g_ui.createWidget('LootHologram', cell)
      art:setImageSource(hologram)
      g_ui.createWidget('LootOrbCorner', cell):setItemId(row.clientId)
      cell:getChildById('count'):raise()
    else
      cell:getChildById('item'):setItemId(row.clientId)
    end
    cell:getChildById('count'):setText(short(row.count))
    cell:setTooltip(title(row) .. '  x' .. thousands(row.count))
    cell.onClick = function()
      selectedId = row.id
      renderSelection()
    end
    cell.onDoubleClick = function()
      selectedId = row.id
      request('take ' .. row.id .. ' ' .. math.min(100, row.count) .. ' ' .. page .. suffix())
      return true
    end
  end
  child('summary'):setText(tr('%d different items', distinct) .. (pages > 1 and ('  ' .. page .. '/' .. pages) or ''))
  child('prevButton'):setEnabled(page > 1)
  child('nextButton'):setEnabled(page < pages)
  child('autoButton'):setText(autoloot and tr('Autoloot ON: loot goes here') or tr('Autoloot OFF: loot stays in the corpse'))
  child('autoButton'):setColor(autoloot and '#7fe08a' or '#ffb4a8')
  renderSelection()
end

-- ===================== Botones =====================
function open()
  waitingToOpen = true
  search = ''
  child('searchEdit'):setText('')
  request('open 1')
end

function close()
  if window then window:hide() end
  if button then button:setOn(false) end
end

function toggle()
  if window:isVisible() then
    close()
  else
    open()
  end
end

function doSearch()
  search = child('searchEdit'):getText():gsub('|', ' '):trim()
  request('open 1' .. suffix())
end

function changePage(step)
  local target = math.max(1, math.min(pages, page + step))
  if target ~= page then
    request('open ' .. target .. suffix())
  end
end

function takeAmount()
  local row = selectedRow()
  if not row then return end
  local amount = math.floor(tonumber(child('amountEdit'):getText()) or 0)
  if amount < 1 then
    setStatus(tr('Type a valid amount'), false)
    return
  end
  request('take ' .. row.id .. ' ' .. math.min(amount, row.count) .. ' ' .. page .. suffix())
end

function takeAll()
  local row = selectedRow()
  if row then
    request('take ' .. row.id .. ' ' .. row.count .. ' ' .. page .. suffix())
  end
end

function toggleAutoLoot()
  request('auto ' .. page .. suffix())
end

-- ===================== Servidor =====================
function onLootOpcode(protocol, opcode, buffer)
  local lines = split(buffer or '', '\n')
  local header = split(table.remove(lines, 1) or '', '|')
  local kind = header[1]
  if kind == 'new' then
    if not window:isVisible() then
      unseen = unseen + (tonumber(header[2]) or 0)
      showBadge()
    end
  elseif kind == 'msg' then
    setStatus(header[3] or '', header[2] == '1')
  elseif kind == 'list' then
    page, pages = tonumber(header[2]) or 1, tonumber(header[3]) or 1
    distinct = tonumber(header[4]) or 0
    autoloot = header[5] == '1'
    rows = {}
    for _, line in ipairs(lines) do
      local f = split(line, '|')
      rows[#rows + 1] = {id = tonumber(f[1]) or 0, clientId = tonumber(f[2]) or 0, count = tonumber(f[3]) or 0, name = f[4] or ''}
    end
    if waitingToOpen then
      waitingToOpen = false
      selectedId = nil
      setStatus('')
      window:show()
      window:raise()
      window:focus()
      button:setOn(true)
      unseen = 0
      showBadge()
    end
    render()
  end
end

local function onGameEnd()
  close()
  unseen = 0
  showBadge()
end

function init()
  window = g_ui.displayUI('loot')
  window:hide()
  child('title'):setText(tr('Loot bag'))
  child('searchButton'):setText(tr('Search'))
  child('takeButton'):setText(tr('Take'))
  child('takeAllButton'):setText(tr('Take all'))
  child('amountEdit'):setText('100')
  child('searchEdit'):setTooltip(tr('Search item'))
  child('searchEdit').onKeyPress = function(widget, keyCode)
    if keyCode == KeyEnter then
      doSearch()
      return true
    end
    return false
  end

  -- en la barra de arriba, junto a la mochila (el orden esta en client_topmenu: gameButtonOrder)
  button = modules.client_topmenu.addRightGameToggleButton('lootButton', tr('Loot bag'), '/game_loot/images/bag_menu', toggle)
  button:setOn(false)
  badge = g_ui.createWidget('LootBadge', button)

  ProtocolGame.registerExtendedOpcode(OPCODE_LOOT_BAG, onLootOpcode)
  connect(g_game, {onGameEnd = onGameEnd})
end

function terminate()
  ProtocolGame.unregisterExtendedOpcode(OPCODE_LOOT_BAG)
  disconnect(g_game, {onGameEnd = onGameEnd})
  if button then button:destroy() button = nil badge = nil end
  if window then window:destroy() window = nil end
end
