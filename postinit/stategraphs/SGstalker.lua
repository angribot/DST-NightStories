local MioCorruption = require("nightstories/miocorruption")

-- Vanilla brains/stalkerbrain.lua:StalkerBrain:CheckRitualBoss (765779): perform_corrupt only rechecks entity validity after approaching the boss.
AddStategraphPostInit("SGstalker", function(sg)
	local event = sg.events.perform_corrupt
	local perform = event.fn
	event.fn = function(inst, data)
		if not MioCorruption.IsControlling(data and data.target) then
			return perform(inst, data)
		end
	end
end)
