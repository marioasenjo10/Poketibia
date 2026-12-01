local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

local count = {}
local transfer = {}

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)			end
function onCreatureSay(cid, type, msg)		npcHandler:onCreatureSay(cid, type, msg)		end
function onThink()		npcHandler:onThink()		end

local voices = { {key = "bank.voice"} }
npcHandler:addModule(VoiceModule:new(voices))

local function greetCallback(cid)
	count[cid], transfer[cid] = nil, nil
	return true
end

local function creatureSayCallback(cid, type, msg)
	if not npcHandler:isFocused(cid) then
		return false
	end
	local player = Player(cid)
	local function said(...)
		for _, word in ipairs({...}) do
			if msgcontains(msg, word) then
				return true
			end
		end
		return false
	end
---------------------------- help ------------------------
	if said('bank account', 'cuenta', 'conta') then
		npcHandler:say({T(player, "bank.account_1"), T(player, "bank.account_2")}, cid)
		npcHandler.topic[cid] = 0
		return true
---------------------------- balance ---------------------
	elseif said('balance', 'saldo') then
		npcHandler.topic[cid] = 0
		if player:getBankBalance() >= 100000000 then
			npcHandler:say(T(player, "bank.richest", player:getBankBalance()), cid)
			return true
		elseif player:getBankBalance() >= 10000000 then
			npcHandler:say(T(player, "bank.ten_millions", player:getBankBalance()), cid)
			return true
		elseif player:getBankBalance() >= 1000000 then
			npcHandler:say(T(player, "bank.million", player:getBankBalance()), cid)
			return true
		elseif player:getBankBalance() >= 100000 then
			npcHandler:say(T(player, "bank.pretty_penny", player:getBankBalance()), cid)
			return true
		else
			npcHandler:say(T(player, "bank.balance", player:getBankBalance()), cid)
			return true
		end
---------------------------- deposit ---------------------
	elseif said('deposit', 'ingresar') then
		count[cid] = player:getMoney()
		if count[cid] < 1 then
			npcHandler:say(T(player, "bank.not_enough_gold"), cid)
			npcHandler.topic[cid] = 0
			return false
		end
		if said('all', 'todo', 'tudo') then
			count[cid] = player:getMoney()
			npcHandler:say(T(player, "bank.ask_deposit", count[cid]), cid)
			npcHandler.topic[cid] = 2
			return true
		else
			if string.match(msg,'%d+') then
				count[cid] = getMoneyCount(msg)
				if count[cid] < 1 then
					npcHandler:say(T(player, "bank.not_enough_gold"), cid)
					npcHandler.topic[cid] = 0
					return false
				end
				npcHandler:say(T(player, "bank.ask_deposit", count[cid]), cid)
				npcHandler.topic[cid] = 2
				return true
			else
				npcHandler:say(T(player, "bank.how_much_deposit"), cid)
				npcHandler.topic[cid] = 1
				return true
			end
		end
		if not isValidMoney(count[cid]) then
			npcHandler:say(T(player, "bank.cant_deposit"), cid)
			npcHandler.topic[cid] = 0
			return false
		end
	elseif npcHandler.topic[cid] == 1 then
		count[cid] = getMoneyCount(msg)
		if isValidMoney(count[cid]) then
			npcHandler:say(T(player, "bank.ask_deposit", count[cid]), cid)
			npcHandler.topic[cid] = 2
			return true
		else
			npcHandler:say(T(player, "bank.not_enough_gold"), cid)
			npcHandler.topic[cid] = 0
			return true
		end
	elseif npcHandler.topic[cid] == 2 then
		if said('yes', 'si', 'sim') then
			if player:getMoney() >= tonumber(count[cid]) then
				player:depositMoney(count[cid])
				npcHandler:say(T(player, "bank.deposited", count[cid]), cid)
			else
				npcHandler:say(T(player, "bank.not_enough_gold"), cid)
			end
		elseif said('no', 'nao') then
			npcHandler:say(T(player, "bank.as_you_wish"), cid)
		end
		npcHandler.topic[cid] = 0
		return true
---------------------------- withdraw --------------------
	elseif said('withdraw', 'retirar', 'sacar') then
		if string.match(msg,'%d+') then
			count[cid] = getMoneyCount(msg)
			if isValidMoney(count[cid]) then
				npcHandler:say(T(player, "bank.ask_withdraw", count[cid]), cid)
				npcHandler.topic[cid] = 7
			else
				npcHandler:say(T(player, "bank.not_in_account"), cid)
				npcHandler.topic[cid] = 0
			end
			return true
		else
			npcHandler:say(T(player, "bank.how_much_withdraw"), cid)
			npcHandler.topic[cid] = 6
			return true
		end
	elseif npcHandler.topic[cid] == 6 then
		count[cid] = getMoneyCount(msg)
		if isValidMoney(count[cid]) then
			npcHandler:say(T(player, "bank.ask_withdraw", count[cid]), cid)
			npcHandler.topic[cid] = 7
		else
			npcHandler:say(T(player, "bank.not_in_account"), cid)
			npcHandler.topic[cid] = 0
		end
		return true
	elseif npcHandler.topic[cid] == 7 then
		if said('yes', 'si', 'sim') then
			if player:getFreeCapacity() >= getMoneyWeight(count[cid]) then
				if not player:withdrawMoney(count[cid]) then
					npcHandler:say(T(player, "bank.not_in_account"), cid)
				else
					npcHandler:say(T(player, "bank.withdrawn", count[cid]), cid)
				end
			else
				npcHandler:say(T(player, "bank.no_room"), cid)
			end
			npcHandler.topic[cid] = 0
		elseif said('no', 'nao') then
			npcHandler:say(T(player, "bank.king"), cid)
			npcHandler.topic[cid] = 0
		end
		return true
---------------------------- transfer --------------------
	elseif said('transfer') then
		npcHandler:say(T(player, "bank.how_much_transfer"), cid)
		npcHandler.topic[cid] = 11
	elseif npcHandler.topic[cid] == 11 then
		count[cid] = getMoneyCount(msg)
		if player:getBankBalance() < count[cid] then
			npcHandler:say(T(player, "bank.not_in_account"), cid)
			npcHandler.topic[cid] = 0
			return true
		end
		if isValidMoney(count[cid]) then
			npcHandler:say(T(player, "bank.transfer_to", count[cid]), cid)
			npcHandler.topic[cid] = 12
		else
			npcHandler:say(T(player, "bank.not_in_account"), cid)
			npcHandler.topic[cid] = 0
		end
	elseif npcHandler.topic[cid] == 12 then
		transfer[cid] = msg
		if player:getName() == transfer[cid] then
			npcHandler:say(T(player, "bank.transfer_self"), cid)
			npcHandler.topic[cid] = 0
			return true
		end
		if playerExists(transfer[cid]) then
			npcHandler:say(T(player, "bank.transfer_confirm", count[cid], transfer[cid]), cid)
			npcHandler.topic[cid] = 13
		else
			npcHandler:say(T(player, "bank.no_player"), cid)
			npcHandler.topic[cid] = 0
		end
	elseif npcHandler.topic[cid] == 13 then
		if said('yes', 'si', 'sim') then
			if not player:transferMoneyTo(transfer[cid], count[cid]) then
				npcHandler:say(T(player, "bank.transfer_fail"), cid)
			else
				npcHandler:say(T(player, "bank.transferred", count[cid], transfer[cid]), cid)
				transfer[cid] = nil
			end
		elseif said('no', 'nao') then
			npcHandler:say(T(player, "bank.something_else"), cid)
		end
		npcHandler.topic[cid] = 0
---------------------------- money exchange --------------
	elseif msgcontains(msg, 'change gold') then
		npcHandler:say(T(player, "bank.how_many_platinum"), cid)
		npcHandler.topic[cid] = 14
	elseif npcHandler.topic[cid] == 14 then
		if getMoneyCount(msg) < 1 then
			npcHandler:say(T(player, "bank.no_gold_coins"), cid)
			npcHandler.topic[cid] = 0
		else
			count[cid] = getMoneyCount(msg)
			npcHandler:say(T(player, "bank.gold_to_platinum", count[cid] * 100, count[cid]), cid)
			npcHandler.topic[cid] = 15
		end
	elseif npcHandler.topic[cid] == 15 then
		if said('yes', 'si', 'sim') then
			if player:removeItem(2148, count[cid] * 100) then
				player:addItem(2152, count[cid])
				npcHandler:say(T(player, "bank.here"), cid)
			else
				npcHandler:say(T(player, "bank.no_gold_coins"), cid)
			end
		else
			npcHandler:say(T(player, "bank.help_else"), cid)
		end
		npcHandler.topic[cid] = 0
	elseif msgcontains(msg, 'change platinum') then
		npcHandler:say(T(player, "bank.platinum_into"), cid)
		npcHandler.topic[cid] = 16
	elseif npcHandler.topic[cid] == 16 then
		if msgcontains(msg, 'gold') then
			npcHandler:say(T(player, "bank.platinum_how_many_gold"), cid)
			npcHandler.topic[cid] = 17
		elseif msgcontains(msg, 'crystal') then
			npcHandler:say(T(player, "bank.how_many_crystal"), cid)
			npcHandler.topic[cid] = 19
		else
			npcHandler:say(T(player, "bank.help_else"), cid)
			npcHandler.topic[cid] = 0
		end
	elseif npcHandler.topic[cid] == 17 then
		if getMoneyCount(msg) < 1 then
			npcHandler:say(T(player, "bank.no_platinum_coins"), cid)
			npcHandler.topic[cid] = 0
		else
			count[cid] = getMoneyCount(msg)
			npcHandler:say(T(player, "bank.platinum_to_gold", count[cid], count[cid] * 100), cid)
			npcHandler.topic[cid] = 18
		end
	elseif npcHandler.topic[cid] == 18 then
		if said('yes', 'si', 'sim') then
			if player:removeItem(2152, count[cid]) then
				player:addItem(2148, count[cid] * 100)
				npcHandler:say(T(player, "bank.here"), cid)
			else
				npcHandler:say(T(player, "bank.no_platinum_coins"), cid)
			end
		else
			npcHandler:say(T(player, "bank.help_else"), cid)
		end
		npcHandler.topic[cid] = 0
	elseif npcHandler.topic[cid] == 19 then
		if getMoneyCount(msg) < 1 then
			npcHandler:say(T(player, "bank.no_platinum_coins"), cid)
			npcHandler.topic[cid] = 0
		else
			count[cid] = getMoneyCount(msg)
			npcHandler:say(T(player, "bank.platinum_to_crystal", count[cid] * 100, count[cid]), cid)
			npcHandler.topic[cid] = 20
		end
	elseif npcHandler.topic[cid] == 20 then
		if said('yes', 'si', 'sim') then
			if player:removeItem(2152, count[cid] * 100) then
				player:addItem(2160, count[cid])
				npcHandler:say(T(player, "bank.here"), cid)
			else
				npcHandler:say(T(player, "bank.no_platinum_coins"), cid)
			end
		else
			npcHandler:say(T(player, "bank.help_else"), cid)
		end
		npcHandler.topic[cid] = 0
	elseif msgcontains(msg, 'change crystal') then
		npcHandler:say(T(player, "bank.how_many_crystal_change"), cid)
		npcHandler.topic[cid] = 21
	elseif npcHandler.topic[cid] == 21 then
		if getMoneyCount(msg) < 1 then
			npcHandler:say(T(player, "bank.no_crystal_coins"), cid)
			npcHandler.topic[cid] = 0
		else
			count[cid] = getMoneyCount(msg)
			npcHandler:say(T(player, "bank.crystal_to_platinum", count[cid], count[cid] * 100), cid)
			npcHandler.topic[cid] = 22
		end
	elseif npcHandler.topic[cid] == 22 then
		if said('yes', 'si', 'sim') then
			if player:removeItem(2160, count[cid])  then
				player:addItem(2152, count[cid] * 100)
				npcHandler:say(T(player, "bank.here"), cid)
			else
				npcHandler:say(T(player, "bank.no_crystal_coins"), cid)
			end
		else
			npcHandler:say(T(player, "bank.help_else"), cid)
		end
		npcHandler.topic[cid] = 0
	end
	return true
end

keywordHandler:addKeyword({'money'}, StdModule.say, {npcHandler = npcHandler, textKey = "bank.kw_money"})
keywordHandler:addKeyword({'dinero'}, StdModule.say, {npcHandler = npcHandler, textKey = "bank.kw_money"})
keywordHandler:addKeyword({'dinheiro'}, StdModule.say, {npcHandler = npcHandler, textKey = "bank.kw_money"})
keywordHandler:addKeyword({'change'}, StdModule.say, {npcHandler = npcHandler, textKey = "bank.kw_change"})
keywordHandler:addKeyword({'bank'}, StdModule.say, {npcHandler = npcHandler, textKey = "bank.kw_money"})
keywordHandler:addKeyword({'banco'}, StdModule.say, {npcHandler = npcHandler, textKey = "bank.kw_money"})
keywordHandler:addKeyword({'advanced'}, StdModule.say, {npcHandler = npcHandler, textKey = "bank.kw_advanced"})
keywordHandler:addKeyword({'avanzada'}, StdModule.say, {npcHandler = npcHandler, textKey = "bank.kw_advanced"})
keywordHandler:addKeyword({'avancada'}, StdModule.say, {npcHandler = npcHandler, textKey = "bank.kw_advanced"})
keywordHandler:addKeyword({'help'}, StdModule.say, {npcHandler = npcHandler, textKey = "bank.kw_help"})
keywordHandler:addKeyword({'ayuda'}, StdModule.say, {npcHandler = npcHandler, textKey = "bank.kw_help"})
keywordHandler:addKeyword({'ajuda'}, StdModule.say, {npcHandler = npcHandler, textKey = "bank.kw_help"})
keywordHandler:addKeyword({'functions'}, StdModule.say, {npcHandler = npcHandler, textKey = "bank.kw_help"})
keywordHandler:addKeyword({'funciones'}, StdModule.say, {npcHandler = npcHandler, textKey = "bank.kw_help"})
keywordHandler:addKeyword({'funcoes'}, StdModule.say, {npcHandler = npcHandler, textKey = "bank.kw_help"})
keywordHandler:addKeyword({'basic'}, StdModule.say, {npcHandler = npcHandler, textKey = "bank.kw_help"})
keywordHandler:addKeyword({'basica'}, StdModule.say, {npcHandler = npcHandler, textKey = "bank.kw_help"})
keywordHandler:addKeyword({'job'}, StdModule.say, {npcHandler = npcHandler, textKey = "bank.kw_job"})
keywordHandler:addKeyword({'trabajo'}, StdModule.say, {npcHandler = npcHandler, textKey = "bank.kw_job"})
keywordHandler:addKeyword({'trabalho'}, StdModule.say, {npcHandler = npcHandler, textKey = "bank.kw_job"})

npcHandler:setCallback(CALLBACK_GREET, greetCallback)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:localize(MESSAGE_GREET, "bank.greet")
npcHandler:localize(MESSAGE_FAREWELL, "npc.farewell")
npcHandler:localize(MESSAGE_WALKAWAY, "npc.farewell")
npcHandler:addModule(FocusModule:new())
