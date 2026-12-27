-- Montar, volar y surfear con el traje y los colores de cada uno.
-- El Pokemon va como montura (lookMount) y encima va el entrenador sentado (RIDER_LOOKS), con las piezas de su altura (lookAddons).
-- Las tablas las pone tools/visual/poner-dibujos.bat junto con los dibujos del cliente; si estan vacias, se monta como antes.
RIDER_LOOKS = {}
MOUNT_SEATS = {}
RIDER_LOOKS_OLD = {}
dofile('data/lib/core/ridelooks_datos.lua')

local trainerOf = {}
for _, looksByTrainer in ipairs({RIDER_LOOKS_OLD, RIDER_LOOKS}) do
	for trainer, looks in pairs(looksByTrainer) do
		for _, look in ipairs(looks) do
			trainerOf[look] = trainer
		end
	end
end

-- traje para ir sobre el Pokemon cuyo dibujo de montar es 'look'
function Player.getRideOutfit(self, look)
	local seat = MOUNT_SEATS[look]
	if not seat then
		return {lookType = look, lookHead = 0, lookBody = 0, lookLegs = 0, lookFeet = 0, lookTypeEx = 0, lookAddons = 0}
	end
	local outfit = self:getOutfit()
	-- si ya va montado (cada casilla de agua lo vuelve a poner), su traje es el del jinete; con un traje sin jinete, el Pokemon Trainer
	local trainer = trainerOf[outfit.lookType] or outfit.lookType
	if not RIDER_LOOKS[trainer] then
		trainer = self:getSex() == PLAYERSEX_MALE and 1970 or 1971
	end
	return {
		lookType = RIDER_LOOKS[trainer][seat[1]], lookAddons = seat[2], lookMount = look, lookTypeEx = 0,
		lookHead = outfit.lookHead, lookBody = outfit.lookBody, lookLegs = outfit.lookLegs, lookFeet = outfit.lookFeet
	}
end
