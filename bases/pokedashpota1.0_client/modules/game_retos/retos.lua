-- Ventana del altar de un legendario (data/lib/core/retos.lua). La estela del mapa es un objeto (tools/visual/salas.zip). El servidor manda por el opcode 103:
--   ask|id|nombre|puede|titulo|nivel|equipo|aviso|premio|nota|entrar|cancelar     al pisar la runa
-- Al aceptar, el cliente contesta con el id. Los textos llegan ya en el idioma del jugador.
local OPCODE_RETOS = 103
-- medallon dentro de la imagen de la estela (192x240): centro y lado del retrato
local FACE_X, FACE_Y, FACE_SIZE = 96 / 192, 84 / 240, 104 / 192

local window = nil

local function artwork(name)
  return '/game_pokedex/artwork/' .. name:lower() .. '.png'
end

local function closeWindow()
  if window then
    window:destroy()
    window = nil
  end
end

-- estela de la ventana, de w x h, con su retrato
local function layout(stele, name, w, h)
  stele:setSize({ width = w, height = h })
  local face = stele:getChildById('face')
  local size = math.floor(w * FACE_SIZE)
  face:setSize({ width = size, height = size })
  face:setMarginLeft(math.floor(w * FACE_X - size / 2))
  face:setMarginTop(math.floor(h * FACE_Y - size / 2))
  face:setImageSource(artwork(name))
end

local function showAsk(f)
  closeWindow()
  local id, name, can = f[1], f[2], f[3] == '1'
  window = g_ui.createWidget('RetoWindow', rootWidget)
  local stele = window:getChildById('stele')
  stele:setImageSource('/game_retos/images/' .. id)
  layout(stele, name, 240, 300)
  window:getChildById('title'):setText(f[4])
  window:getChildById('level'):setText(f[5])
  window:getChildById('team'):setText(f[6])
  window:getChildById('warning'):setText(f[7])
  window:getChildById('prize'):setText(f[8])
  local note = window:getChildById('note')
  note:setText(f[9])
  note:setColor(can and '#8fd16a' or '#ff9d94')
  local enter, cancel = window:getChildById('enter'), window:getChildById('cancel')
  enter:setText(f[10])
  enter:setVisible(can)
  enter.onClick = function()
    closeWindow()
    local protocol = g_game.getProtocolGame()
    if protocol then protocol:sendExtendedOpcode(OPCODE_RETOS, id) end
  end
  cancel:setText(f[11])
  cancel.onClick = closeWindow
  window.onEscape = closeWindow
  window:raise()
  window:focus()
  g_effects.fadeIn(window, 200)
end

local function onRetos(protocol, opcode, buffer)
  local kind, rest = buffer:match('^(%a+)|(.*)$')
  if kind == 'ask' then
    local f = {}
    for part in (rest .. '|'):gmatch('(.-)|') do f[#f + 1] = part end
    if f[11] then showAsk(f) end
  end
end

-- al apartarse de la runa la ventana ya no vale
local function onMove()
  closeWindow()
end

local function onGameEnd()
  closeWindow()
end

function init()
  g_ui.importStyle('retos')
  ProtocolGame.registerExtendedOpcode(OPCODE_RETOS, onRetos)
  connect(g_game, { onGameEnd = onGameEnd })
  connect(LocalPlayer, { onPositionChange = onMove })
end

function terminate()
  ProtocolGame.unregisterExtendedOpcode(OPCODE_RETOS)
  disconnect(g_game, { onGameEnd = onGameEnd })
  disconnect(LocalPlayer, { onPositionChange = onMove })
  onGameEnd()
end
