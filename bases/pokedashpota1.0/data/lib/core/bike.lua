-- La bici la tiene todo el mundo desde el principio, fija en la casilla BICI de la barra de abajo
-- (piernas). No se puede mover, vender, comerciar ni perder al morir. Usarla: actions/scripts/poke/bike.lua.
BIKE_ID = 27634

-- bajarse de la bici (los combates con lideres se hacen a pie)
function Player.leaveBike(self)
	if not self:isOnBike() then
		return
	end
	self:removeCondition(CONDITION_OUTFIT)
	self:changeSpeed(self:getBaseSpeed() - self:getSpeed())
	self:setStorageValue(storageBike, -1)
end

-- se llama al entrar (creaturescripts/scripts/firstitems.lua)
function Player.ensureBike(self)
	local current = self:getSlotItem(CONST_SLOT_LEGS)
	if current and current:getId() == BIKE_ID then
		return
	end
	if current then
		-- lo que ocupaba la casilla (el contador de monedas antiguo, por ejemplo) pasa a la mochila:
		-- primero se copia y solo si ha cabido se quita el original
		local backpack = self:getSlotItem(CONST_SLOT_BACKPACK)
		local copy = backpack and backpack:addItem(current:getId(), math.max(1, current:getCount()))
		if not copy then
			self:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(self, "bike.no_room"))
			return
		end
		if current:hasAttribute(ITEM_ATTRIBUTE_SPECIAL) then
			copy:setAttribute(ITEM_ATTRIBUTE_SPECIAL, current:getAttribute(ITEM_ATTRIBUTE_SPECIAL))
		end
		current:remove()
	end
	-- las bicis sueltas de antes sobran
	local spare = self:getItemCount(BIKE_ID)
	if spare > 0 then
		self:removeItem(BIKE_ID, spare)
	end
	self:addItem(BIKE_ID, 1, false, 1, CONST_SLOT_LEGS)
end
