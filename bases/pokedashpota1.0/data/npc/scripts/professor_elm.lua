-- Profesor Elm (Pueblo Primavera, Johto): amigo de Oak. Da las misiones de Johto (capitulo 2).
-- Con "kanto" devuelve al jugador a Pueblo Paleta (lib/core/progression.lua).
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)              npcHandler:onCreatureAppear(cid)            end
function onCreatureDisappear(cid)           npcHandler:onCreatureDisappear(cid)         end
function onCreatureSay(cid, type, msg)      npcHandler:onCreatureSay(cid, type, msg)    end
function onThink()                          npcHandler:onThink()                        end

local function creatureSayCallback(cid, type, msg)
	if not npcHandler:isFocused(cid) then
		return false
	end
	local player = Player(cid)
	if not player then
		return false
	end
	if msgcontains(msg, 'kanto') then
		-- pregunta antes: con el dialogo abierto, Enter pulsaba el boton y te ibas sin querer. "no" va primero por lo mismo
		npcHandler.topic[cid] = 1
		selfSay(T(player, "johto.travel_ask"), cid)
	elseif npcHandler.topic[cid] == 1 and msgcontains(msg, 'no') or msgcontains(msg, 'nao') or msgcontains(msg, 'n\227o') then
		npcHandler.topic[cid] = 0
		selfSay(T(player, "johto.elm_bye"), cid)
		npcHandler:releaseFocus(cid)
	elseif npcHandler.topic[cid] == 1 and (msgcontains(msg, 'si') or msgcontains(msg, 'sim') or msgcontains(msg, 'yes')) then
		npcHandler.topic[cid] = 0
		selfSay(T(player, "johto.travel_back"), cid)
		progressionTravel(player, "kanto")
		npcHandler:releaseFocus(cid)
	elseif msgcontains(msg, 'bye') or msgcontains(msg, 'adios') or msgcontains(msg, 'tchau') then
		selfSay(T(player, "johto.elm_bye"), cid)
		npcHandler:releaseFocus(cid)
	end
	return true
end

local function creatureGreetCallback(cid, message)
	local player = Player(cid)
	if player and progressionOnElmGreet(player) then
		return false
	end
	if player then
		npcHandler:setMessage(MESSAGE_GREET, progressionElmText(player) or T(player, "johto.elm_greet", player:getName()))
		npcHandler:setMessage(MESSAGE_FAREWELL, T(player, "johto.elm_bye"))
		npcHandler:setMessage(MESSAGE_WALKAWAY, T(player, "johto.elm_bye"))
	end
	return true
end

npcHandler:setCallback(CALLBACK_GREET, creatureGreetCallback)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())
