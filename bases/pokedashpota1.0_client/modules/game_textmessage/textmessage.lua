MessageSettings = {
  none            = {},
  consoleRed      = { color = TextColors.red,    consoleTab='Default' },
  consoleOrange   = { color = TextColors.orange, consoleTab='Default' },
  consoleBlue     = { color = TextColors.blue,   consoleTab='Default' },
  centerRed       = { color = '#ff9d94',    consoleTab='Server Log', screenTarget='lowCenterLabel' },
  centerGreen     = { color = '#9be7a4',  consoleTab='Server Log', screenTarget='highCenterLabel',   consoleOption='showInfoMessagesInConsole' },
  centerWhite     = { color = TextColors.white,  consoleTab='Server Log', screenTarget='middleCenterLabel', consoleOption='showEventMessagesInConsole' },
  bottomWhite     = { color = TextColors.white,  consoleTab='Server Log', screenTarget='statusLabel',       consoleOption='showEventMessagesInConsole' },
  status          = { color = TextColors.white,  consoleTab='Server Log', screenTarget='statusLabel',       consoleOption='showStatusMessagesInConsole' },
  statusSmall     = { color = TextColors.white,                           screenTarget='statusLabel' },
  private         = { color = TextColors.lightblue,                       screenTarget='privateLabel' }
}

MessageTypes = {
  [MessageModes.MonsterSay] = MessageSettings.consoleOrange,
  [MessageModes.MonsterYell] = MessageSettings.consoleOrange,
  [MessageModes.BarkLow] = MessageSettings.consoleOrange,
  [MessageModes.BarkLoud] = MessageSettings.consoleOrange,
  [MessageModes.Failure] = MessageSettings.statusSmall,
  [MessageModes.Login] = MessageSettings.bottomWhite,
  [MessageModes.Game] = MessageSettings.centerWhite,
  [MessageModes.Status] = MessageSettings.status,
  [MessageModes.Warning] = MessageSettings.centerRed,
  [MessageModes.Look] = MessageSettings.centerGreen,
  [MessageModes.Loot] = MessageSettings.centerGreen,
  [MessageModes.Red] = MessageSettings.consoleRed,
  [MessageModes.Blue] = MessageSettings.consoleBlue,
  [MessageModes.PrivateFrom] = MessageSettings.consoleBlue,

  [MessageModes.GamemasterBroadcast] = MessageSettings.consoleRed,

  [MessageModes.DamageDealed] = MessageSettings.status,
  [MessageModes.DamageReceived] = MessageSettings.status,
  [MessageModes.Heal] = MessageSettings.status,
  [MessageModes.Exp] = MessageSettings.status,

  [MessageModes.DamageOthers] = MessageSettings.none,
  [MessageModes.HealOthers] = MessageSettings.none,
  [MessageModes.ExpOthers] = MessageSettings.none,

  [MessageModes.TradeNpc] = MessageSettings.centerWhite,
  [MessageModes.Guild] = MessageSettings.centerWhite,
  [MessageModes.Party] = MessageSettings.centerGreen,
  [MessageModes.PartyManagement] = MessageSettings.centerWhite,
  [MessageModes.TutorialHint] = MessageSettings.centerWhite,
  [MessageModes.BeyondLast] = MessageSettings.centerWhite,
  [MessageModes.Report] = MessageSettings.consoleRed,
  [MessageModes.HotkeyUse] = MessageSettings.centerGreen,

  [254] = MessageSettings.private
}

messagesPanel = nil

function init()
  for messageMode, _ in pairs(MessageTypes) do
    registerMessageMode(messageMode, displayMessage)
  end

  connect(g_game, 'onGameEnd', clearMessages)
  messagesPanel = g_ui.loadUI('textmessage', modules.game_interface.getRootPanel())
end

function terminate()
  for messageMode, _ in pairs(MessageTypes) do
    unregisterMessageMode(messageMode, displayMessage)
  end

  disconnect(g_game, 'onGameEnd', clearMessages)
  clearMessages()
  messagesPanel:destroy()
end

function calculateVisibleTime(text)
  return math.max(#text * 100, 4000)
end

-- avisos que escribe el propio .exe del servidor, siempre en ingles: se traducen aqui
local ENGINE_MESSAGES = {
  ['You may not logout during or immediately after a fight!'] = function() return tr('You may not logout during or immediately after a fight!') end,
  ['Your questlog has been updated.'] = function() return tr('Your tasks have been updated.') end,
  ['You cannot use this object.'] = function() return tr('You cannot use this object.') end,
  ['You cannot move this object.'] = function() return tr('You cannot move this object.') end,
  ['You cannot throw there.'] = function() return tr('You cannot throw there.') end,
  ['You are too far away.'] = function() return tr('You are too far away.') end,
  ['Too far away.'] = function() return tr('Too far away.') end,
  ['Sorry, not possible.'] = function() return tr('Sorry, not possible.') end,
  ['There is not enough room.'] = function() return tr('There is not enough room.') end,
  ['You are exhausted.'] = function() return tr('You are exhausted.') end,
  ['You cannot put more objects in this container.'] = function() return tr('You cannot put more objects in this container.') end,
}

local function translateEngineText(text)
  local exact = ENGINE_MESSAGES[text]
  if exact then return exact() end
  local amount = text:match('^You gained (%d+) experience points?%.?$')
  if amount then return tr('You gained %s experience points.', amount) end
  local from, to = text:match('^You advanced from [Ll]evel (%d+) to [Ll]evel (%d+)%.?$')
  if from then return tr('You advanced from level %s to level %s.', from, to) end
  return translateCombatText(text)
end

-- dano y curas (consola y parte de abajo). Los nombres de Pokemon se quedan como estan
local COMBAT_MESSAGES = {
  { '^You lose (%d+) hitpoints? due to an attack by (.+)%.$', function(n, who) return tr('You lose %s health: attack by %s.', n, who) end },
  { '^You lose (%d+) hitpoints? due to your own attack%.$', function(n) return tr('You lose %s health.', n) end },
  { '^You lose (%d+) hitpoints?%.$', function(n) return tr('You lose %s health.', n) end },
  { '^You were healed by (.+) for (%d+) hitpoints?%.$', function(who, n) return tr('%s heals you for %s health.', who, n) end },
  { '^You were healed for (%d+) hitpoints?%.$', function(n) return tr('You recover %s health.', n) end },
  { '^You healed? yourself for (%d+) hitpoints?%.$', function(n) return tr('You recover %s health.', n) end },
  { '^You healed? (.+) for (%d+) hitpoints?%.$', function(who, n) return tr('You heal %s for %s health.', who, n) end },
  { '^(.+) loses (%d+) hitpoints? due to your attack%.$', function(who, n) return tr('%s loses %s health to your attack.', who, n) end },
  { '^(.+) loses (%d+) hitpoints? due to an attack by (.+)%.$', function(who, n, by) return tr('%s loses %s health: attack by %s.', who, n, by) end },
  { '^(.+) loses (%d+) hitpoints?%.$', function(who, n) return tr('%s loses %s health.', who, n) end },
  { '^(.+) was healed for (%d+) hitpoints?%.$', function(who, n) return tr('%s recovers %s health.', who, n) end },
  { '^You are paraly[sz]ed%.$', function() return tr('You are paralysed') .. '.' end },
  { '^You are poisoned%.$', function() return tr('You are poisoned') .. '.' end },
  { '^You are burning%.$', function() return tr('You are burning') .. '.' end },
  { '^You are freezing%.$', function() return tr('You are freezing') .. '.' end },
  { '^You are bleeding%.$', function() return tr('You are bleeding') .. '.' end },
  { '^You are drowning%.$', function() return tr('You are drowning') .. '.' end },
  { '^You are cursed%.$', function() return tr('You are cursed') .. '.' end },
  { '^You are electrified%.$', function() return tr('You are electrified') .. '.' end },
}

function translateCombatText(text)
  for _, entry in ipairs(COMBAT_MESSAGES) do
    local a, b, c = text:match(entry[1])
    if a then
      -- los nombres llegan como "a shiny rattata" o "A rattata"
      local function name(value)
        value = value:gsub('^[Aa]n? ', ''):gsub("(%a)([%w']*)", function(first, rest) return first:upper() .. rest end)
        return value
      end
      if not tonumber(a) and a ~= text then a = name(a) end
      return entry[2](a, b and name(b), c and name(c)) -- los numeros se quedan igual
    end
  end
  return text
end

function displayMessage(mode, text)
  if not g_game.isOnline() then return end

  local msgtype = MessageTypes[mode]
  if not msgtype then
    return
  end

  if msgtype == MessageSettings.none then return end

  -- sin los avisos de Tibia al usar objetos con tecla o casilla ("Using one of 79 poke balls...",
  -- "Using the last ..."): se usa y punto
  if mode == MessageModes.HotkeyUse or text:find('^Using one of ') or text:find('^Using the last ') then return end

  text = translateEngineText(text)

  if msgtype.consoleTab ~= nil and (msgtype.consoleOption == nil or modules.client_options.getOption(msgtype.consoleOption)) then
    modules.game_console.addText(text, msgtype, tr(msgtype.consoleTab))
    --TODO move to game_console
  end

  if msgtype.screenTarget then
    local label = messagesPanel:recursiveGetChildById(msgtype.screenTarget)
    label:setText(text)
    label:setColor(msgtype.color)
    label:setVisible(true)
    removeEvent(label.hideEvent)
    label.hideEvent = scheduleEvent(function() label:setVisible(false) end, calculateVisibleTime(text))
  end
end

function displayPrivateMessage(text)
  displayMessage(254, text)
end

function displayStatusMessage(text)
  displayMessage(MessageModes.Status, text)
end

function displayFailureMessage(text)
  displayMessage(MessageModes.Failure, text)
end

function displayGameMessage(text)
  displayMessage(MessageModes.Game, text)
end

function displayBroadcastMessage(text)
  displayMessage(MessageModes.Warning, text)
end

function clearMessages()
  for _i,child in pairs(messagesPanel:recursiveGetChildren()) do
    if child:getId():match('Label') then
      child:hide()
      removeEvent(child.hideEvent)
    end
  end
end

function LocalPlayer:onAutoWalkFail(player)
  modules.game_textmessage.displayFailureMessage(tr('There is no way.'))
end
