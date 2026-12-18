local AddStategraphPostInit = AddStategraphPostInit
GLOBAL.setfenv(1, GLOBAL)

-- Vanilla brains/stalkerbrain.lua:StalkerBrain:CheckRitualBoss (765779): perform_corrupt only rechecks entity validity after approaching the boss.
AddStategraphPostInit("SGstalker", function(sg)
	local event = sg.events.perform_corrupt
	local perform = event.fn
	event.fn = function(inst, data)
		if not NS_ACTIONS.MIOHEARTCORRUPT.IsControlling(data and data.target) then
			return perform(inst, data)
		end
	end
end)
