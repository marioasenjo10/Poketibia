-- Conversacion con los NPC: retrato, texto y un boton por cada palabra entre llaves ({si}, {no}, {trade}...).
-- Pulsar un boton manda esa palabra, igual que escribirla en el chat (que sigue funcionando).

local CLOSE_DISTANCE = 13    -- casillas a las que se cierra al alejarse (los lideres contestan desde el puesto, a 10-12)
local REPLY_WAIT = 4000      -- sin mas respuesta del NPC, se cierra
local LONG_TEXT = 70         -- letras a partir de las que se abre aunque no pregunte
local PLAIN_TIME = 9000      -- un mensaje sin preguntas se queda este tiempo

local LABELS = { si = 'S\237', no = 'No', sim = 'Sim', ['n\227o'] = 'N\227o', yes = 'Yes' }

local dialog = nil
local npcName, npcPos = nil, nil
local hideEvent, watchEvent = nil, nil

local function child(id)
  return dialog:recursiveGetChildById(id)
end

function hide()
  removeEvent(hideEvent)
  removeEvent(watchEvent)
  hideEvent, watchEvent = nil, nil
  npcName, npcPos = nil, nil
  if dialog then dialog:hide() end
end

local function hideLater(ms)
  removeEvent(hideEvent)
  hideEvent = scheduleEvent(hide, ms)
end

local function watch()
  watchEvent = nil
  local player = g_game.getLocalPlayer()
  local pos = player and player:getPosition()
  if not npcPos or not pos or pos.z ~= npcPos.z
    or math.max(math.abs(pos.x - npcPos.x), math.abs(pos.y - npcPos.y)) > CLOSE_DISTANCE then
    return hide()
  end
  watchEvent = scheduleEvent(watch, 500)
end

local function say(word)
  if not g_game.isOnline() or not npcName then return end
  g_game.talkPrivate(MessageModes.NpcTo, npcName, word)
end

local function findNpc(name, pos)
  for _, creature in ipairs(g_map.getSpectators(pos, false) or {}) do
    if creature:getName() == name and not creature:isPlayer() then return creature end
  end
  return nil
end

local function addReply(word, label, color)
  local button = g_ui.createWidget('NpcReplyButton', child('replies'))
  button:setText(label)
  button:setWidth(math.max(70, button:getTextSize().width + 28))
  button:addAnchor(AnchorTop, 'parent', AnchorTop)
  button:addAnchor(AnchorLeft, 'parent', AnchorLeft)
  if color then button:setImageColor(color) end
  button.onClick = function()
    say(word)
    for _, other in ipairs(child('replies'):getChildren()) do other:setEnabled(false) end
    hideLater(REPLY_WAIT)
  end
end

-- reparte los botones en filas (el revisor del tren puede ofrecer cinco ciudades). Devuelve lo que ocupan
local function placeReplies()
  local replies = child('replies')
  local x, y, room = 0, 0, dialog:getWidth() - 122
  for _, button in ipairs(replies:getChildren()) do
    local width = button:getWidth()
    if x > 0 and x + width > room then x, y = 0, y + 36 end
    button:setMarginLeft(x)
    button:setMarginTop(y)
    x = x + width + 8
  end
  replies:setHeight(y + 30)
  return y + 44
end

local function layout()
  if not dialog:isVisible() then return end
  local message = child('message')
  local height = math.max(36, message:getTextSize().height + 4)
  message:setHeight(height)
  local buttons = child('replies'):isVisible() and placeReplies() or 0
  dialog:setHeight(math.max(108, 38 + height + buttons + 16))
end

-- las frases cortas sin preguntas (en pleno combate, por ejemplo) no abren la ventana
function showsText(name, text)
  if not dialog then return false end
  return (dialog:isVisible() and npcName == name) or #text >= LONG_TEXT or text:find('{.-}') ~= nil
end

function onTalk(name, level, mode, text, channelId, pos)
  if mode ~= MessageModes.NpcFrom and mode ~= MessageModes.NpcFromStartBlock then return end
  if not pos or not dialog then return end
  local words, seen = {}, {}
  for word in text:gmatch('{(.-)}') do
    word = word:gsub(',.*$', '')
    if word ~= '' and not seen[word:lower()] then
      seen[word:lower()] = true
      words[#words + 1] = word
    end
  end
  if not showsText(name, text) then return end

  -- el "no" siempre el ultimo: unos NPC preguntan "si / no" y otros "no / si"
  for i = #words - 1, 1, -1 do
    local word = words[i]:lower()
    if word == 'no' or word == 'n\227o' or word == 'nao' then
      table.insert(words, (table.remove(words, i)))
    end
  end

  npcName, npcPos = name, pos
  child('nameLabel'):setText(tr(name))
  -- "... desafiarme? {si} / {no}": esas respuestas ya son los botones
  local shown = text:gsub('%s*{[^}]*}%s*/%s*{[^}]*}%s*$', '')
  child('message'):setText((shown:gsub('[{}]', '')))
  local npc = findNpc(name, pos)
  child('portrait'):setVisible(npc ~= nil)
  if npc then setPortrait(child('portrait'), npc:getOutfit()) end

  local replies = child('replies')
  replies:destroyChildren()
  replies:setVisible(#words > 0)
  for _, word in ipairs(words) do
    addReply(word, LABELS[word:lower()] or word:sub(1, 1):upper() .. word:sub(2), word:lower() == 'no' and '#4a5160' or nil)
  end
  if #words > 0 and not seen['no'] and not seen['n\227o'] and not seen['nao'] then
    addReply('bye', tr('Bye'), '#4a5160')
  end

  dialog:show()
  dialog:raise()
  scheduleEvent(layout, 1)
  removeEvent(hideEvent)
  hideEvent = nil
  if #words == 0 then hideLater(PLAIN_TIME) end
  if not watchEvent then watchEvent = scheduleEvent(watch, 500) end
end

function init()
  dialog = g_ui.displayUI('npcdialog')
  dialog:hide()
  -- el clic se queda en la ventana: si no, el jugador andaria hasta ahi
  dialog.onMousePress = function() return true end
  child('closeButton').onClick = function()
    say('bye')
    hide()
  end
  connect(g_game, { onTalk = onTalk, onGameEnd = hide })
end

function terminate()
  disconnect(g_game, { onTalk = onTalk, onGameEnd = hide })
  hide()
  dialog:destroy()
  dialog = nil
end
