deathWindow = nil

-- El servidor suelta a quien ha caido y el cliente, unos segundos despues, termina la partida (a veces con el
-- aviso "se ha perdido la conexion"). Eso quitaba esta ventana y dejaba la lista de personajes. Ahora solo se
-- cierra con sus botones, que valen igual con la partida ya terminada.

-- lo pregunta onGameConnectionError (client_entergame/characterlist.lua) para no sacar el aviso
function isOpen()
  return deathWindow ~= nil
end

local function onGameEnd()
  if not deathWindow then return end
  scheduleEvent(function()
    if deathWindow then
      CharacterList.hide()
      deathWindow:raise()
      deathWindow:focus()
    end
  end, 50)
end

function init()
  g_ui.importStyle('deathwindow')

  connect(g_game, { onDeath = display,
                    onGameStart = reset,
                    onGameEnd = onGameEnd })
end

function terminate()
  disconnect(g_game, { onDeath = display,
                       onGameStart = reset,
                       onGameEnd = onGameEnd })

  reset()
end

function reset()
  if deathWindow then
    deathWindow:destroy()
    deathWindow = nil
  end
end

function display(deathType, penalty)
  displayDeadMessage()
  openWindow(deathType, penalty)
end

function displayDeadMessage()
  local advanceLabel = modules.game_interface.getRootPanel():recursiveGetChildById('middleCenterLabel')
  if advanceLabel:isVisible() then return end

  modules.game_textmessage.displayGameMessage(tr('You are dead.'))
end

function openWindow(deathType, penalty)
  if deathWindow then
    deathWindow:destroy()
    return
  end

  deathWindow = g_ui.createWidget('DeathWindow', rootWidget)

  deathWindow:raise()
  deathWindow:focus()
  deathWindow:getChildById('labelText'):setText(tr('A wild Pokemon was too strong this time. You will wake up at the Pokemon Center of your city: heal your team there before going out again.'))

  local okButton = deathWindow:getChildById('buttonOk')
  local cancelButton = deathWindow:getChildById('buttonCancel')

  -- el servidor no contesta al "cerrar sesion" de quien ha muerto: con safeLogout el cliente esperaba
  -- diez segundos y salia "se ha perdido la conexion". Se corta aqui y se vuelve a entrar (reset cierra la ventana)
  local okFunc = function()
    reset()
    g_game.forceLogout()
    scheduleEvent(function()
      if not g_game.isOnline() then
        CharacterList.doLogin()
      end
    end, 300)
  end
  local cancelFunc = function()
    reset()
    g_game.forceLogout()
    if not g_game.isOnline() then
      CharacterList.showAgain()
    end
  end

  deathWindow.onEnter = okFunc
  deathWindow.onEscape = cancelFunc

  okButton.onClick = okFunc
  cancelButton.onClick = cancelFunc
end
