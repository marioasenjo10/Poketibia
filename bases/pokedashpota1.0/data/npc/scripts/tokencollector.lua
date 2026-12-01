local numberPremier = {}
local priceBags = 25

local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)              npcHandler:onCreatureAppear(cid)            end
function onCreatureDisappear(cid)           npcHandler:onCreatureDisappear(cid)         end
function onCreatureSay(cid, type, msg)      npcHandler:onCreatureSay(cid, type, msg)    end
function onThink()                          npcHandler:onThink()                        end

local bags = {"aerodactyl", "charizard", "chikorita", "dragonite", "eevee", "espeon", "flareon", "golduck", "haunter",
	"jolteon", "jynx", "machamp", "marowak", "mr. mime", "pidgeot", "pikachu", "sandslash", "scyther", "scizor", "sneasel",
	"snorlax", "umbreon", "vaporeon", "victrebeel", "wartortle"}
local chosenBag = {}

local function isYes(msg)
	return msgcontains(msg, 'sim') or msgcontains(msg, 'yes') or msgcontains(msg, 'si')
end

local function endTalk(cid)
	npcHandler.topic[cid] = 0
	npcHandler:releaseFocus(cid)
end

function creatureSayCallback(cid, type, msg)
	if not npcHandler:isFocused(cid) then
		return false
	end
	local player = Player(cid)
	if not player then
		return false
	end

	if msgcontains(msg, 'bye') or msgcontains(msg, 'no') or msgcontains(msg, 'nao') then
		selfSay(T(player, "npc.maybe_later"), cid)
		npcHandler:releaseFocus(cid)
		return true
	elseif msgcontains(msg, 'sell') or msgcontains(msg, 'buy') or msgcontains(msg, 'comprar') or msgcontains(msg, 'vender') or msgcontains(msg, 'help') then
		selfSay(T(player, "tokens.help"), cid)
		return true
	elseif msgcontains(msg, 'premier') or msgcontains(msg, 'premierball') then
		selfSay(T(player, "tokens.how_many"), cid)
		npcHandler.topic[cid] = 1
		return true
	elseif npcHandler.topic[cid] == 1 then
		local number = tonumber(msg)
		if number and number > 0 and number == math.floor(number) then
			numberPremier[cid] = number
			selfSay(T(player, "tokens.confirm_balls", number, number * 5), cid)
			npcHandler.topic[cid] = 2
		else
			selfSay(T(player, "tokens.how_many"), cid)
		end
		return true
	elseif npcHandler.topic[cid] == 2 and isYes(msg) then
		if player:removeTokens(numberPremier[cid]) then
			selfSay(T(player, "tokens.got_balls"), cid)
			player:addItem("empty premierball", numberPremier[cid] * 5)
		else
			selfSay(T(player, "tokens.not_enough"), cid)
		end
		endTalk(cid)
		return true
	elseif msgcontains(msg, 'bag') or msgcontains(msg, 'bags') then
		selfSay(T(player, "tokens.bags", "{" .. table.concat(bags, "}, {") .. "}"), cid)
		return true
	end

	for _, bag in ipairs(bags) do
		if msgcontains(msg, bag) then
			chosenBag[cid] = bag
			selfSay(T(player, "tokens.confirm_bag", priceBags, bag), cid)
			npcHandler.topic[cid] = 3
			return true
		end
	end

	if npcHandler.topic[cid] == 3 and chosenBag[cid] and isYes(msg) then
		if player:removeTokens(priceBags) then
			selfSay(T(player, "tokens.got_bag"), cid)
			player:addItem(chosenBag[cid] .. " bag", 1)
		else
			selfSay(T(player, "tokens.not_enough"), cid)
		end
		endTalk(cid)
	end
	return true
end

npcHandler:localize(MESSAGE_GREET, "tokens.greet")
npcHandler:localize(MESSAGE_DECLINE, "npc.maybe_later")
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())
