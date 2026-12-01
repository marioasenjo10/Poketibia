-- Premios por llegar a un nivel, una sola vez por personaje. Las Premier Balls son un objeto de prestigio
-- (se compraran con diamantes): aqui solo se regalan en hitos como este.
-- Se mira al subir de nivel (creaturescripts/scripts/traineradvance.lua) y al entrar (firstitems.lua), por
-- si ya tenia el nivel o no le cabia el premio.
levelMilestones = {
	{level = 100, storage = 5200010, itemId = 26683, count = 30, name = "Premier Balls"},
}

function Player.checkLevelMilestones(self, level)
	if self:getGroup():getAccess() then
		return
	end
	level = level or self:getLevel()
	for _, milestone in ipairs(levelMilestones) do
		if level >= milestone.level and self:getStorageValue(milestone.storage) < 1 then
			-- sin dejarlo caer al suelo: si no cabe, no se marca y se reintenta al volver a entrar
			if self:addItem(milestone.itemId, milestone.count, false) then
				self:setStorageValue(milestone.storage, 1)
				self:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(self, "milestone.got", milestone.level, milestone.count, milestone.name))
			else
				self:sendTextMessage(MESSAGE_EVENT_ADVANCE, T(self, "milestone.no_room", milestone.count, milestone.name, milestone.level))
			end
		end
	end
end
