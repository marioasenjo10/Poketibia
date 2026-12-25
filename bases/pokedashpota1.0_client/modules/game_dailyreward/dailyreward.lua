-- Calendario del premio diario. El servidor (data/lib/core/dailyreward.lua) sella el dia solo y manda por el opcode 99:
--   daily|abrir 1/0|dias sellados|mes|dias para el mes siguiente|sellado hoy 1/0
--   r|dia|sobres|dinero|id de cliente del objeto|cantidad|nombre
-- Al pulsar el boton se pide con "premiodiario ver" (g_game.talk solo funciona dentro de un clic).

local OPCODE = 99
local DAYS = 28
local MONTHS = { 'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December' }

window = nil
dailyButton = nil

local function child(id)
  return window:recursiveGetChildById(id)
end

local function split(line)
  local parts = {}
  for part in (line .. '|'):gmatch('(.-)|') do parts[#parts + 1] = part end
  return parts
end

local function money(n)
  local text = tostring(math.floor(n)):reverse():gsub('(%d%d%d)', '%1.'):reverse()
  return '$' .. text:gsub('^%.', '')
end

local function drawCell(day, state, reward)
  local cell = g_ui.createWidget('DailyCell', child('dailyGrid'))
  local stamped = day <= state.days
  local today = state.stamped and day == state.days
  cell:getChildById('day'):setText(today and tr('Today') or tostring(day))
  cell:getChildById('day'):setColor(today and '#f2c14e' or stamped and '#5fd08a' or '#8b95a5')
  cell:setBorderColor(today and '#f2c14e' or stamped and '#2f7d4f' or '#2c3039')
  cell:setBackgroundColor(stamped and '#1d2b24' or '#14161b')
  cell:getChildById('tick'):setVisible(stamped)
  local lines = {}
  if reward then
    if reward.packs > 0 then
      cell:getChildById('pack'):setVisible(true)
      lines[#lines + 1] = tr('%d pack(s)', reward.packs)
    elseif reward.clientId > 0 then
      cell:getChildById('item'):setItemId(reward.clientId)
      cell:getChildById('item'):setVisible(true)
    end
    if reward.money > 0 then lines[#lines + 1] = money(reward.money) end
    if reward.clientId > 0 then lines[#lines + 1] = reward.count .. 'x ' .. reward.name end
  end
  cell:getChildById('text'):setText(lines[1] or '')
  cell:setTooltip(tr('Day %d', day) .. (#lines > 0 and '\n' .. table.concat(lines, '\n') or ''))
end

function onDailyOpcode(protocol, opcode, buffer)
  local state, rewards = nil, {}
  for line in (buffer .. '\n'):gmatch('(.-)\n') do
    local p = split(line)
    if p[1] == 'daily' then
      state = { open = p[2] == '1', days = tonumber(p[3]) or 0, month = tonumber(p[4]) or 1, left = tonumber(p[5]) or 1, stamped = p[6] == '1' }
    elseif p[1] == 'r' then
      rewards[tonumber(p[2])] = { packs = tonumber(p[3]) or 0, money = tonumber(p[4]) or 0, clientId = tonumber(p[5]) or 0, count = tonumber(p[6]) or 0, name = p[7] or '' }
    end
  end
  if not state then return end
  child('dailyTitle'):setText(tr('Daily reward') .. ' - ' .. tr(MONTHS[state.month]))
  child('dailyInfo'):setText(tr('You have logged in %d days this month. They do not need to be in a row.', state.days))
  child('dailyFoot'):setText(tr('A new calendar starts in %d days. One reward per account each day.', state.left))
  child('dailyGrid'):destroyChildren()
  for day = 1, DAYS do drawCell(day, state, rewards[day]) end
  if state.open then show() end
end

function show()
  window:show()
  window:raise()
  window:focus()
  if dailyButton then dailyButton:setOn(true) end
end

function hide()
  window:hide()
  if dailyButton then dailyButton:setOn(false) end
end

function toggle()
  if window:isVisible() then
    hide()
  elseif g_game.isOnline() then
    g_game.talk('premiodiario ver')
  end
end

function init()
  window = g_ui.displayUI('dailyreward')
  window:hide()
  dailyButton = modules.client_topmenu.addRightGameToggleButton('dailyRewardButton', tr('Daily reward'), '/game_dailyreward/images/button', toggle)
  dailyButton:setOn(false)
  ProtocolGame.registerExtendedOpcode(OPCODE, onDailyOpcode)
  connect(g_game, { onGameEnd = hide })
end

function terminate()
  ProtocolGame.unregisterExtendedOpcode(OPCODE)
  disconnect(g_game, { onGameEnd = hide })
  if dailyButton then dailyButton:destroy() dailyButton = nil end
  window:destroy()
  window = nil
end
