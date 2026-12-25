-- Carlota, mostrador del Salon de Torneos: al saludarla se abre la ventana del torneo (lib/core/tcgtournament.lua)
local words = {"hi", "hola", "hello", "oi", "ola", "torneo", "torneio", "tournament"}

function onCreatureAppear(creature) end
function onCreatureDisappear(creature) end
function onThink() end

function onCreatureSay(creature, type, message)
	local player = Player(creature)
	if not player or getDistanceTo(player:getId()) > 4 then
		return
	end
	message = message:lower()
	for _, word in ipairs(words) do
		if message == word then
			selfTurn(DIRECTION_SOUTH)
			selfSay(T(player, "tour.greet", player:getName()))
			return tcgTourOpenWindow(player)
		end
	end
end
