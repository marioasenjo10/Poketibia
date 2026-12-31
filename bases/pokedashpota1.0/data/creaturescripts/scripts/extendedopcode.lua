local OPCODE_LANGUAGE = 1
local OPCODE_SKILLBAR = 52
local OPCODE_ACTIVE_REQUEST = 71

function onExtendedOpcode(player, opcode, buffer)
	if opcode == OPCODE_LANGUAGE then
		-- idioma del cliente (lib/core/i18n.lua). En este servidor suele llegar por la talkaction pkdlang
		player:setLanguage(buffer)
	elseif opcode == OPCODE_SKILLBAR then
		-- Smart Combo: el cliente manda el numero del ataque (1..12)
		local i = tonumber(buffer)
		if i and i >= 1 and i <= #moveWords and i == math.floor(i) then
			doSummonMove(player, i)
		end
	elseif opcode == OPCODE_ACTIVE_REQUEST then
		-- el cliente pide los datos del pokemon que esta fuera (al cargar la interfaz)
		local summon = player:getSummon()
		local ball = player:getUsingBall()
		if summon then
			-- sin ball encontrada los cooldowns salen a 0, pero el panel funciona igual
			sendSummonInfo(player, summon, ball)
		else
			player:sendExtendedOpcode(70, "")
		end
		player:refreshPokemonBar({}, {})
	elseif opcode == retoSettings.opcode then
		-- ventana del altar de un legendario (lib/core/retos.lua)
		retoOnAnswer(player, buffer)
	elseif opcode == OPCODE_POKEDEX then
		onPokedexOpcode(player, buffer)
	end
end
