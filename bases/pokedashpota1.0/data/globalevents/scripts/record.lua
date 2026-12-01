function onRecord(current, old)
	addEvent(i18nBroadcast, 150, "misc.record", current)
	return true
end
